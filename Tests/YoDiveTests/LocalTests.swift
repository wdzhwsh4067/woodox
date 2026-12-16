import AppKit
import XCTest
@testable import YoDiveCore

final class LocalTests: XCTestCase {
    func check(_ phrase: String, _ want: String..., file: StaticString = #filePath, line: UInt = #line) {
        let got = LocalCommand.parse(phrase)?.map { c in
            "\(c.name) " + ["name", "text", "keys", "lines"].compactMap { c.args[$0].map { "\($0)" } }.joined() + (c.args["double"] as? Bool == true ? " x2" : "")
        }
        XCTAssertEqual(got ?? [], want, file: file, line: line)
    }

    func testChinese() {
        check("打开备忘录", "open_app 备忘录")
        check("帮我打开微信，然后点文件传输助手", "open_app 微信", "click 文件传输助手")
        check("点击发送按钮。", "click 发送")
        check("点一下发送", "click 发送")
        check("双击简历", "click 简历 x2")
        check("输入你好然后按回车", "type_text 你好", "press return")
        check("按发送", "click 发送")
        check("往下滚一点", "scroll 10")
        check("向上翻", "scroll -10")
        check("复制", "press cmd+c")
        check("今天天气怎么样")
        check("打开微信然后今天天气怎么样")
    }

    func testEnglish() {
        check("Open Safari", "open_app Safari")
        check("please click on the Send button", "click Send")
        check("open Notes and then type Hello there", "open_app Notes", "type_text Hello there")
        check("press command F", "press command+f")
        check("Scroll down a bit", "scroll 10")
        check("double click Budget", "click Budget x2")
        check("what's the weather")
        check("type the theme is blue", "type_text the theme is blue")
    }

    func testEveryCommandIsAValidAction() throws {
        for phrase in ["点发送", "按回车", "按 command 加 f", "往下滚", "undo", "打开微信", "type hi"] + LocalCommand.shortcuts.keys {
            for c in try XCTUnwrap(LocalCommand.parse(phrase), phrase) { XCTAssertNoThrow(try Action.parse(name: c.name, args: c.args), phrase) }
        }
    }

    func testOrdinalsAndStop() {
        XCTAssertEqual(LocalCommand.ordinal("第二个"), 2)
        XCTAssertEqual(LocalCommand.ordinal("点第三个"), 3)
        XCTAssertEqual(LocalCommand.ordinal("the second one"), 2)
        XCTAssertNil(LocalCommand.ordinal("发送"))
        XCTAssertTrue(LocalCommand.isStop("停！"))
        XCTAssertFalse(LocalCommand.isStop("停车场"))
    }

    func testFindsAppsByChineseAndEnglishName() {
        XCTAssertEqual(Apps.find("备忘录")?.lastPathComponent, "Notes.app")
        XCTAssertEqual(Apps.find("notes")?.lastPathComponent, "Notes.app")
        XCTAssertEqual(Apps.find("计算器")?.lastPathComponent, "Calculator.app")
        XCTAssertEqual(Apps.find("Safari")?.lastPathComponent, "Safari.app")
        XCTAssertNil(Apps.find("没有这个软件"))
        XCTAssertNil(Apps.find("../../etc"))
    }

    func testPicksTheSecondMatchOnRequest() async {
        let log = Log()
        let shot = Shot(image: Self.twoMoms(), bounds: CGRect(x: 0, y: 0, width: 1200, height: 800))
        let s = LocalSession(performer: Performer(act: false, capture: { shot }, approve: { _ in false }), update: log.add)
        await s.run(text: "点妈妈")
        guard case .ambiguous(let boxes)? = log.outcomes.last else { return XCTFail("\(log.outcomes)") }
        XCTAssertEqual(boxes.count, 2)
        await s.run(text: "第二个")
        XCTAssertEqual(log.outcomes.last, .practice(label: "妈妈"))
        await s.run(text: "点不存在的东西")
        XCTAssertEqual(log.outcomes.last, .notFound)
    }

    func testRiskyClickIsDeclinedWithoutApproval() async {
        let asked = Log()
        let shot = Shot(image: SessionTests.chat(), bounds: CGRect(x: 0, y: 0, width: 1200, height: 800))
        let p = Performer(act: true, capture: { shot }, approve: { asked.questions.append($0); return false })
        let outcome = await p.perform(LocalCommand.parse("点发送")![0])
        XCTAssertEqual(outcome, .declined)
        XCTAssertTrue(asked.questions.first?.contains("发送") ?? false)
    }

    static func twoMoms() -> CGImage {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 800, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1200, height: 800).fill()
        for p in [NSPoint(x: 100, y: 650), NSPoint(x: 600, y: 200)] {
            ("妈妈" as NSString).draw(at: p, withAttributes: [.font: NSFont.systemFont(ofSize: 28), .foregroundColor: NSColor.black])
        }
        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage!
    }
}

final class Log: @unchecked Sendable {
    var outcomes: [Outcome] = []
    var questions: [String] = []
    func add(_ u: Update) { if case .step(_, let o) = u { outcomes.append(o) } }
}
