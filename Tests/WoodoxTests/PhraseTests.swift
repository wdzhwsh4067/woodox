import XCTest
@testable import WoodoxCore

/// Every phrase promised in docs/commands.md has to be understood.
final class PhraseTests: XCTestCase {
    func testDocumentedPhrases() {
        let phrases: [String: [String]] = [
            "open_app": ["open Notes", "launch Notes", "switch to Notes", "打开备忘录", "启动备忘录", "切换到备忘录", "切到备忘录"],
            "click": ["click Send", "tap Send", "double-click Resume", "点发送", "点击发送", "点一下发送", "点开发送", "单击发送", "双击简历"],
            "type_text": ["type hello", "write hello", "输入你好", "打字你好"],
            "press": ["press command F", "hit command F", "按回车", "按下回车", "按一下回车", "copy", "复制", "paste", "粘贴", "cut", "剪切",
                      "undo", "撤销", "select all", "全选", "save", "保存", "find", "查找", "new tab", "新标签页", "refresh", "刷新",
                      "close window", "关闭窗口", "新建"],
            "scroll": ["scroll down", "scroll up", "page down", "page up", "往下滚", "向上翻", "下一页", "上一页"],
        ]
        for (name, list) in phrases {
            for phrase in list { XCTAssertEqual(LocalCommand.parse(phrase)?.map(\.name), [name], phrase) }
        }
        for phrase in ["stop", "cancel", "停", "停止", "停下", "别动", "取消"] { XCTAssertTrue(LocalCommand.isStop(phrase), phrase) }
        XCTAssertEqual(LocalCommand.ordinal("the second one"), 2)
        XCTAssertEqual(LocalCommand.ordinal("第二个"), 2)
        XCTAssertNil(LocalCommand.parse("打开备忘录，然后随便做点什么"))
    }
}
