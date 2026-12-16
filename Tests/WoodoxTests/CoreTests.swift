import AppKit
import XCTest
@testable import WoodoxCore

final class CoreTests: XCTestCase {
    func box(_ t: String, _ x: CGFloat, _ y: CGFloat) -> TextBox {
        TextBox(text: t, frame: CGRect(x: x - 10, y: y - 5, width: 20, height: 10))
    }

    func testLocate() {
        let boxes = [box("妈妈", 80, 120), box("妈妈", 270, 40), box("发送", 940, 950), box("Send Later", 500, 500)]
        XCTAssertEqual(Grounder.locate(text: "发 送", hint: nil, in: boxes), .found(CGPoint(x: 940, y: 950), label: "发送"))
        XCTAssertEqual(Grounder.locate(text: "send later", hint: nil, in: boxes), .found(CGPoint(x: 500, y: 500), label: "Send Later"))
        XCTAssertEqual(Grounder.locate(text: "妈妈", hint: CGPoint(x: 90, y: 125), in: boxes), .found(CGPoint(x: 80, y: 120), label: "妈妈"))
        guard case .ambiguous = Grounder.locate(text: "妈妈", hint: nil, in: boxes) else { return XCTFail() }
        guard case .ambiguous = Grounder.locate(text: "妈妈", hint: CGPoint(x: 175, y: 80), in: boxes) else { return XCTFail() }
        XCTAssertEqual(Grounder.locate(text: "没有", hint: CGPoint(x: 1, y: 1), in: boxes), .notFound)
    }

    func testPrefersShortLabelsAndAimsAtTheWords() {
        let line = TextBox(text: "请点击发送按钮把消息发出去", frame: CGRect(x: 100, y: 100, width: 260, height: 20))
        guard case .found(let p, let label) = Grounder.locate(text: "发送", hint: nil, in: [line, box("发送S", 900, 950)]) else { return XCTFail() }
        XCTAssertEqual(label, "发送S")
        XCTAssertEqual(p.x, 900, accuracy: 10)
        XCTAssertEqual(Grounder.locate(text: "发送", hint: nil, in: [line]), .found(CGPoint(x: 180, y: 110), label: line.text))
    }

    func testCoordinateClickOnSendStillNeedsConfirmation() throws {
        let a = try Action.parse(name: "click", args: ["target": "green button", "x": 941, "y": 951])
        guard case .click(_, let text, let hint, _) = a,
              case .found(_, let label) = Grounder.locate(text: text, hint: hint, in: [box("发送", 940, 950)]) else { return XCTFail() }
        XCTAssertFalse(a.needsConfirmation())
        XCTAssertTrue(a.needsConfirmation(label: label))
    }

    func testActionRules() throws {
        XCTAssertTrue(try Action.parse(name: "press", args: ["keys": "return"]).needsConfirmation())
        XCTAssertTrue(try Action.parse(name: "press", args: ["keys": "cmd+delete"]).needsConfirmation())
        XCTAssertFalse(try Action.parse(name: "press", args: ["keys": "cmd+f"]).needsConfirmation())
        XCTAssertThrowsError(try Action.parse(name: "type_text", args: ["text": "hi\n"]))
        XCTAssertThrowsError(try Action.parse(name: "press", args: ["keys": "cmd+nope"]))
        XCTAssertThrowsError(try Action.parse(name: "click", args: ["target": "a", "x": 1200, "y": 3]))
        XCTAssertThrowsError(try Action.parse(name: "press", args: ["keys": "escape"]))
        XCTAssertThrowsError(try Action.parse(name: "shell", args: [:]))
    }

    func testQwenWire() throws {
        XCTAssertNil(QwenWire(key: "k", workspace: "evil.com/"))
        let w = try XCTUnwrap(QwenWire(key: "k", workspace: "ws-1"))
        XCTAssertEqual(w.request.url?.host, "ws-1.cn-beijing.maas.aliyuncs.com")
        let done: JSON = ["type": "response.done", "response": ["status": "completed", "output": [
            ["type": "function_call", "call_id": "c1", "name": "press", "arguments": "{\"keys\":\"cmd+f\"}"],
        ]]]
        guard case .calls(let calls)? = w.read(done).first else { return XCTFail() }
        XCTAssertEqual(calls[0].args["keys"] as? String, "cmd+f")
        XCTAssertEqual(w.results([(calls[0], "ok")]).last?["type"] as? String, "response.create")
        XCTAssertTrue(JSONSerialization.isValidJSONObject(w.setup()))
    }

    func testGeminiWire() {
        let w = GeminiWire(key: "k")
        XCTAssertFalse(w.request.url!.absoluteString.contains("key="))
        let m: JSON = ["toolCall": ["functionCalls": [["id": "1", "name": "scroll", "args": ["lines": 5]]]]]
        guard case .calls(let calls)? = w.read(m).first else { return XCTFail() }
        XCTAssertEqual(calls[0].name, "scroll")
        XCTAssertTrue(JSONSerialization.isValidJSONObject(w.setup()))
    }

    func testReadsChineseAndEnglishFromAnImage() throws {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 800, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1200, height: 800).fill()
        for (s, x, y) in [("文件传输助手", 100, 700), ("发送", 1000, 60), ("Settings", 600, 400)] {
            (s as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [.font: NSFont.systemFont(ofSize: 24), .foregroundColor: NSColor.black])
        }
        NSGraphicsContext.restoreGraphicsState()
        let image = try XCTUnwrap(rep.cgImage)
        let boxes = try Screen.read(image)
        guard case .found(let p, _) = Grounder.locate(text: "发送", hint: nil, in: boxes) else { return XCTFail("\(boxes)") }
        XCTAssertEqual(p.x, 853, accuracy: 15)
        XCTAssertEqual(p.y, 907, accuracy: 15)
        guard case .found = Grounder.locate(text: "Settings", hint: nil, in: boxes) else { return XCTFail("\(boxes)") }
        XCTAssertLessThanOrEqual(try XCTUnwrap(Screen.jpeg(image)).count, 190_000)
    }
}
