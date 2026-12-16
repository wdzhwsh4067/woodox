import AppKit
import Carbon.HIToolbox
import SwiftUI
import WoodoxCore

@main enum Main {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let model = AppModel()
    private var item: NSStatusItem!
    private var bar: NSPanel!
    private var settings: NSWindow?
    private var hiding: Task<Void, Never>?
    private var hotKey: EventHotKeyRef?

    func applicationDidFinishLaunching(_ note: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = Self.menuIcon
        item.button?.setAccessibilityLabel("Woodox")
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        NSApp.mainMenu = Self.makeMainMenu()
        makeBar()
        registerHotKey()
        model.openSettings = { [weak self] in self?.showSettings() }
        model.onActiveChange = { [weak self] in self?.activeChanged($0) }
        if !AppModel.hasKey(model.provider) || !CGPreflightScreenCaptureAccess() { showSettings() }
    }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool { showSettings(); return true }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector, _ key: String = "", _ flags: NSEvent.ModifierFlags = .command) {
            let i = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            i.target = self
            i.keyEquivalentModifierMask = flags
        }
        add(model.active ? L("Stop", "停止") : L("Start listening", "开始听"), #selector(toggle), "y", [.control, .option])
        add(L("Really do it", "真的动手"), #selector(toggleAct))
        menu.items.last?.state = model.act ? .on : .off
        menu.addItem(.separator())
        add(L("Settings…", "设置…"), #selector(showSettings), ",")
        add(L("Quit Woodox", "退出木牛"), #selector(quit), "q")
    }

    @objc func toggle() { model.toggle() }
    @objc func toggleAct() { model.act.toggle() }
    @objc func quit() { NSApp.terminate(nil) }

    @objc func showSettings() {
        if settings == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
            w.title = L("Woodox Settings", "木牛设置")
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            settings = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    /// Menu bar apps get no menus of their own, and without them Command-Q, Command-W and Command-V do nothing.
    static func makeMainMenu() -> NSMenu {
        let app = NSMenu(title: "Woodox")
        app.addItem(withTitle: L("Quit Woodox", "退出木牛"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let window = NSMenu(title: "Window")
        window.addItem(withTitle: L("Close", "关闭"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: L("Cut", "剪切"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L("Copy", "拷贝"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L("Paste", "粘贴"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L("Select All", "全选"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let main = NSMenu()
        for menu in [app, edit, window] { main.addItem(withTitle: menu.title, action: nil, keyEquivalent: "").submenu = menu }
        return main
    }

    private func makeBar() {
        // Non-activating, so the app you are working in keeps focus, even while you press Allow.
        bar = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        bar.level = .statusBar
        bar.isOpaque = false
        bar.backgroundColor = .clear
        bar.hidesOnDeactivate = false
        bar.becomesKeyOnlyIfNeeded = true
        bar.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let host = NSHostingController(rootView: BarView(model: model))
        host.sizingOptions = .preferredContentSize
        bar.contentViewController = host
        NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: bar, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.placeBar() }
        }
    }

    private func placeBar() {
        guard let area = NSScreen.screens.first?.visibleFrame else { return }
        bar.setFrameOrigin(NSPoint(x: area.midX - bar.frame.width / 2, y: area.minY + 24))
    }

    private func activeChanged(_ active: Bool) {
        hiding?.cancel()
        if active {
            placeBar()
            bar.orderFrontRegardless()
        } else {
            var wait = 1.0
            if case .failed = model.phase { wait = 8 }
            hiding = Task {
                try? await Task.sleep(for: .seconds(wait))
                if !Task.isCancelled { bar.orderOut(nil) }
            }
        }
    }

    /// Control-Option-Y. Carbon hot keys need no extra permission.
    private func registerHotKey() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
            let me = Unmanaged<AppDelegate>.fromOpaque(me!).takeUnretainedValue()
            MainActor.assumeIsolated { me.toggle() }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), nil)
        RegisterEventHotKey(UInt32(kVK_ANSI_Y), UInt32(controlKey | optionKey), EventHotKeyID(signature: 0x596F_4469, id: 1),
                            GetApplicationEventTarget(), 0, &hotKey)
    }

    static let menuIcon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.set()
            // An ox head: horns, ears, a plank face, and a muzzle below a gap.
            for side in [1.0, -1.0] {
                func p(_ x: Double, _ y: Double) -> NSPoint { NSPoint(x: 9 + side * (x - 9), y: y) }
                let horn = NSBezierPath()
                horn.move(to: p(5.2, 5.6))
                horn.curve(to: p(1, 0.8), controlPoint1: p(2.4, 5.6), controlPoint2: p(0.8, 3.6))
                horn.curve(to: p(5.8, 2.9), controlPoint1: p(2.2, 2.4), controlPoint2: p(3.8, 3))
                horn.close()
                horn.fill()
                let ear = NSBezierPath()
                ear.move(to: p(4.4, 6.6)); ear.line(to: p(1, 7)); ear.line(to: p(2, 9.2)); ear.line(to: p(4.7, 9.4))
                ear.close()
                ear.fill()
            }
            let face = NSBezierPath(roundedRect: NSRect(x: 5, y: 2.8, width: 8, height: 8.2), xRadius: 1, yRadius: 1)
            let muzzle = NSBezierPath(roundedRect: NSRect(x: 4, y: 11.9, width: 10, height: 5.4), xRadius: 2, yRadius: 2)
            for (x, y) in [(6.2, 6.8), (10.1, 6.8)] { face.appendOval(in: NSRect(x: x, y: y, width: 1.7, height: 1.7)) }
            for (x, y) in [(6, 13.8), (10.5, 13.8)] { muzzle.appendOval(in: NSRect(x: x, y: y, width: 1.5, height: 1.5)) }
            for shape in [face, muzzle] { shape.windingRule = .evenOdd; shape.fill() }
            return true
        }
        image.isTemplate = true
        return image
    }()
}
