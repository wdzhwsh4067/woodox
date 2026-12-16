import CoreGraphics
import Foundation

public enum Action: Equatable {
    case click(target: String, text: String?, hint: CGPoint?, double: Bool)
    case type(String)
    case press([String])
    case scroll(Int)
    case openApp(String)

    public struct Invalid: Error, CustomStringConvertible {
        public let description: String
    }

    public static func parse(name: String, args: [String: Any]) throws -> Action {
        func string(_ key: String) throws -> String {
            guard let v = args[key] as? String, !v.isEmpty else { throw Invalid(description: "\(name) needs \(key)") }
            return v
        }
        switch name {
        case "click":
            let target = try string("target")
            var hint: CGPoint?
            if let x = (args["x"] as? NSNumber)?.doubleValue, let y = (args["y"] as? NSNumber)?.doubleValue {
                guard (0...1000).contains(x), (0...1000).contains(y) else {
                    throw Invalid(description: "x and y must be between 0 and 1000")
                }
                hint = CGPoint(x: x, y: y)
            }
            let text = args["text"] as? String
            if hint == nil, (text ?? "").isEmpty { throw Invalid(description: "click needs text or x and y") }
            return .click(target: target, text: text, hint: hint, double: args["double"] as? Bool ?? false)
        case "type_text":
            let text = try string("text")
            // A newline sends the message in most chat apps, so it must go through press, which is risk-checked.
            guard !text.contains(where: \.isNewline) else {
                throw Invalid(description: "text must be one line; use press for return")
            }
            return .type(text)
        case "press":
            let keys = try string("keys").lowercased().split(separator: "+").map(String.init)
            guard Keys.parse(keys) != nil else { throw Invalid(description: "unknown keys") }
            return .press(keys)
        case "scroll":
            guard let n = (args["lines"] as? NSNumber)?.intValue, n != 0, abs(n) <= 50 else {
                throw Invalid(description: "lines must be -50...50 and not 0")
            }
            return .scroll(n)
        case "open_app":
            return .openApp(try string("name"))
        default:
            throw Invalid(description: "unknown tool \(name)")
        }
    }

    static let riskyWords = [
        "发送", "发出", "发布", "发表", "删除", "清空", "移除", "支付", "付款", "转账", "购买", "下单", "提交", "确认", "同意", "退出登录", "授权", "安装",
        "send", "post", "publish", "delete", "remove", "erase", "trash", "pay", "buy", "purchase", "order", "transfer",
        "submit", "confirm", "agree", "accept", "sign out", "log out", "authorize", "allow", "install",
    ]

    /// Whether a person has to approve this first. `label` is the text actually found at the click point.
    public func needsConfirmation(label: String = "") -> Bool {
        switch self {
        case .click(let target, let text, _, _):
            let all = [target, text ?? "", label].joined(separator: " ").lowercased()
            return Action.riskyWords.contains { all.contains($0) }
        case .press(let keys):
            // Return sends, command-delete trashes, command-Q can lose work.
            if keys.contains("return") || keys.contains("enter") { return true }
            return Keys.hasCommand(keys) && !Set(keys).isDisjoint(with: ["delete", "backspace", "q"])
        case .type, .scroll, .openApp:
            return false
        }
    }
}

public enum Keys {
    static let modifiers: [String: CGEventFlags] = [
        "cmd": .maskCommand, "command": .maskCommand, "shift": .maskShift,
        "alt": .maskAlternate, "option": .maskAlternate, "ctrl": .maskControl, "control": .maskControl,
    ]
    /// Escape is left out on purpose: it is the user's stop key.
    static let codes: [String: CGKeyCode] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13,
        "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "9": 25, "7": 26,
        "8": 28, "0": 29, "o": 31, "u": 32, "i": 34, "p": 35, "return": 36, "enter": 36, "l": 37, "j": 38, "k": 40,
        ",": 43, "n": 45, "m": 46, "tab": 48, "space": 49, "delete": 51, "backspace": 51,
        "home": 115, "pageup": 116, "end": 119, "pagedown": 121, "left": 123, "right": 124, "down": 125, "up": 126,
    ]

    public static func parse(_ keys: [String]) -> (code: CGKeyCode, flags: CGEventFlags)? {
        guard let last = keys.last, let code = codes[last] else { return nil }
        var flags: CGEventFlags = []
        for k in keys.dropLast() {
            guard let m = modifiers[k] else { return nil }
            flags.insert(m)
        }
        return (code, flags)
    }

    static func hasCommand(_ keys: [String]) -> Bool { keys.contains("cmd") || keys.contains("command") }
}
