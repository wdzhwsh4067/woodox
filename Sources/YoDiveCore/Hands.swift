import AppKit
import Carbon.HIToolbox

/// Posts real mouse and keyboard events.
public enum Hands {
    struct Refused: Error, CustomStringConvertible { let description: String }
    static let source = CGEventSource(stateID: .privateState)

    static func click(_ p: CGPoint, double: Bool) async throws {
        // The model must never press YoDive's own buttons, such as Allow.
        if coversOwnWindow(p) { throw Refused(description: "YoDive's own window is there; pick another way") }
        CGEvent(mouseEventSource: source, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap)
        try await Task.sleep(for: .milliseconds(40))
        for n in 1...(double ? 2 : 1) {
            for type in [CGEventType.leftMouseDown, .leftMouseUp] {
                let e = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: p, mouseButton: .left)
                e?.setIntegerValueField(.mouseEventClickState, value: Int64(n))
                e?.post(tap: .cghidEventTap)
            }
        }
    }

    static func coversOwnWindow(_ p: CGPoint) -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[CFString: Any]] ?? []
        return windows.contains { w in
            guard w[kCGWindowOwnerPID] as? Int32 == getpid(), let b = w[kCGWindowBounds] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b) else { return false }
            return r.contains(p)
        }
    }

    static func type(_ text: String) async throws {
        for ch in text {
            try Task.checkCancellation()
            // macOS turns this on while a password field has focus.
            if IsSecureEventInputEnabled() { throw Refused(description: "a password field is focused; the user must type it") }
            let units = Array(String(ch).utf16)
            for down in [true, false] {
                let e = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down)
                e?.flags = []
                e?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                e?.post(tap: .cghidEventTap)
            }
            try await Task.sleep(for: .milliseconds(6))
        }
    }

    static func press(_ keys: [String]) {
        guard let k = Keys.parse(keys) else { return }
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: source, virtualKey: k.code, keyDown: down)
            e?.flags = k.flags
            e?.post(tap: .cghidEventTap)
        }
    }

    static func scroll(_ lines: Int) {
        CGEvent(scrollWheelEvent2Source: source, units: .line, wheelCount: 1, wheel1: Int32(-lines), wheel2: 0, wheel3: 0)?
            .post(tap: .cghidEventTap)
    }

    static func open(_ name: String) throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-a", name]
        p.standardError = FileHandle.nullDevice
        // `open -a` also accepts paths; only take plain app names.
        guard !name.contains("/"), !name.hasPrefix("-") else { throw Refused(description: "not an app name") }
        try p.run()
        p.waitUntilExit()
        if p.terminationStatus != 0 { throw Refused(description: "no app called \(name)") }
    }

    /// Asks the person, then gives focus back to the app they were in.
    @MainActor public static func confirm(_ what: String) async -> Bool {
        let front = NSWorkspace.shared.frontmostApplication
        let alert = NSAlert()
        alert.messageText = L("Allow this?", "允许这一步吗？")
        alert.informativeText = what
        alert.addButton(withTitle: L("Don't allow", "不允许"))
        alert.addButton(withTitle: L("Allow", "允许"))
        NSApp.activate(ignoringOtherApps: true)
        let ok = alert.runModal() == .alertSecondButtonReturn
        front?.activate()
        try? await Task.sleep(for: .milliseconds(250))
        return ok
    }
}

public let chinese = Locale.preferredLanguages.first?.hasPrefix("zh") ?? false
public func L(_ en: String, _ zh: String) -> String { chinese ? zh : en }
