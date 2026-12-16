import Foundation

/// Understands plain commands without any model: "open Notes then type hello", "打开微信，然后点文件传输助手".
public enum LocalCommand {
    public static let examples = L("“open Notes”, “click Send”, “type hello”, “press return”, “scroll down”",
                                   "「打开备忘录」「点发送」「输入你好」「按回车」「往下滚」")

    /// Nil when any part is not understood, so half a request is never carried out.
    public static func parse(_ phrase: String) -> [ToolCall]? {
        let marked = phrase.replacingOccurrences(of: "[，,。.]?\\s*(然后再?|接着再?|\\b(and )?then\\b)[，,]?\\s*", with: "\u{1}",
                                                 options: [.regularExpression, .caseInsensitive])
        let parts = marked.split(separator: "\u{1}").map(String.init)
        let calls = parts.enumerated().compactMap { i, p in one(p).map { ToolCall(id: "\(i)", name: $0.0, args: $0.1) } }
        return calls.isEmpty || calls.count != parts.count ? nil : calls
    }

    public static func isStop(_ phrase: String) -> Bool {
        ["停", "停止", "停下", "别动", "stop", "cancel", "取消"].contains(clean(phrase).lowercased())
    }

    /// "第二个", "2", "the second one": which of several matches, counted from 1.
    public static func ordinal(_ phrase: String) -> Int? {
        let s = clean(phrase).lowercased()
            .replacingOccurrences(of: "^(点|选|the |number )|^第|(个| one)$", with: "", options: .regularExpression)
            .replacingOccurrences(of: "^第", with: "", options: .regularExpression)
        let words = [["1", "一", "first", "one"], ["2", "二", "两", "second", "two"], ["3", "三", "third", "three"],
                     ["4", "四", "fourth", "four"], ["5", "五", "fifth", "five"], ["6", "六", "sixth", "six"]]
        return words.firstIndex { $0.contains(s) }.map { $0 + 1 }
    }

    static func clean(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "，。！？,.!?、")))
            .replacingOccurrences(of: "^(请|麻烦你?|帮我|给我|please |can you |could you )+", with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespaces)
    }

    static let shortcuts: [String: String] = [
        "复制": "cmd+c", "copy": "cmd+c", "粘贴": "cmd+v", "paste": "cmd+v", "剪切": "cmd+x", "cut": "cmd+x",
        "撤销": "cmd+z", "undo": "cmd+z", "全选": "cmd+a", "select all": "cmd+a", "保存": "cmd+s", "save": "cmd+s",
        "新建": "cmd+n", "查找": "cmd+f", "find": "cmd+f", "回车": "return", "关闭窗口": "cmd+w", "close window": "cmd+w",
        "新标签页": "cmd+t", "new tab": "cmd+t", "刷新": "cmd+r", "refresh": "cmd+r",
    ]
    static let keyNames: [String: String] = [
        "回车": "return", "回车键": "return", "换行": "return", "空格": "space", "空格键": "space", "删除键": "delete", "退格": "delete",
        "上": "up", "下": "down", "左": "left", "右": "right", "上键": "up", "下键": "down", "左键": "left", "右键": "right",
    ]

    static func one(_ part: String) -> (String, [String: Any])? {
        let s = clean(part)
        if let keys = shortcuts[s.lowercased()] { return ("press", ["keys": keys]) }
        if match(s, "(?:往|向)?下(?:滚动|滚|翻|滑|划)(?:一下|一点|一页)?|下一页|scroll down.*|page down") != nil { return ("scroll", ["lines": 10]) }
        if match(s, "(?:往|向)?上(?:滚动|滚|翻|滑|划)(?:一下|一点|一页)?|上一页|scroll up.*|page up") != nil { return ("scroll", ["lines": -10]) }
        if let x = match(s, "(?:打开|启动|切换到|切到|open |launch |switch to )(.+)") { return ("open_app", ["name": x]) }
        if let x = match(s, "(?:双击|double[- ]click (?:on )?)(.+)") { return click(x, double: true) }
        if let x = match(s, "(?:输入|打字|type |write )(.+)") { return ("type_text", ["text": x]) }
        if let x = match(s, "(?:按一下|按下|按|press |hit )(.+)") {
            let keys = keyNames[x.lowercased()] ?? x.lowercased().split { " +加".contains($0) }.joined(separator: "+")
            // "按发送" means the button, not a key.
            return Keys.parse(keys.split(separator: "+").map(String.init)) == nil ? click(x) : ("press", ["keys": keys])
        }
        if let x = match(s, "(?:点击一下|点击|点一下|点开|单击|点|click (?:on )?|tap (?:on )?)(.+)") { return click(x) }
        return nil
    }

    static func click(_ raw: String, double: Bool = false) -> (String, [String: Any])? {
        let x = raw.replacingOccurrences(of: "^the |(的)?按钮$| button$", with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespaces)
        return x.isEmpty ? nil : ("click", ["target": raw, "text": x, "double": double])
    }

    /// The first group of a pattern that has to cover the whole phrase, or "" when it has no group.
    static func match(_ s: String, _ pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: "^(?:\(pattern))$", options: .caseInsensitive),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        guard m.numberOfRanges > 1, let r = Range(m.range(at: 1), in: s) else { return "" }
        return s[r].trimmingCharacters(in: .whitespaces)
    }
}
