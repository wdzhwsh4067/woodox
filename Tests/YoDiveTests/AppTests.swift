import SwiftUI
import XCTest
@testable import YoDiveApp
@testable import YoDiveCore

@MainActor final class AppTests: XCTestCase {
    func model() -> AppModel {
        let name = "yodive-tests"
        UserDefaults().removePersistentDomain(forName: name)
        return AppModel(defaults: UserDefaults(suiteName: name)!)
    }

    func testStartsInPracticeMode() { XCTAssertFalse(model().act) }

    func testApprovalIsRefusedWhenNothingIsRunning() async {
        let ok = await model().ask("press return")
        XCTAssertFalse(ok)
    }

    func testCaptionsFollowTheConversation() {
        let m = model()
        m.show(.heard("打开微信"))
        m.show(.step(ToolCall(id: "1", name: "open_app", args: ["name": "WeChat"]), output: "done"))
        XCTAssertTrue(m.step.hasSuffix("WeChat"))
        m.show(.said("好")); m.show(.said("了"))
        XCTAssertEqual(m.said, "好了")
        m.show(.turnDone); m.show(.said("新的"))
        XCTAssertEqual(m.said, "新的")
        let dry = AppModel.describe(ToolCall(id: "1", name: "press", args: ["keys": "return"]), "dry run: x")
        XCTAssertTrue(dry.contains("return") && dry.count > 14)
    }

    /// Set YODIVE_RENDER to a folder to save pictures of the real windows.
    func testWindowsDraw() throws {
        let out = ProcessInfo.processInfo.environment["YODIVE_RENDER"]
        if let out { Brand.logo = NSImage(contentsOfFile: out + "/logo.png") }
        let m = model()
        m.phase = .listening; m.level = 0.7; m.heard = L("Message Mom that I'll call this weekend", "给妈妈发消息，说我周末打电话")
        m.step = L("Type I'll call you this weekend", "输入 我周末给你打电话")
        try draw(BarView(model: m), out, "bar")
        m.question = ToolCall(id: "1", name: "press", args: ["keys": "return"]).summary + "\n" + L("This may send or submit.", "这一步可能会发送或提交。")
        try draw(BarView(model: m), out, "ask")
        try draw(SettingsView(model: m), out, "settings")
    }

    func draw(_ view: some View, _ folder: String?, _ name: String) throws {
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(origin: .zero, size: host.fittingSize)
        let w = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.backgroundColor = .clear
        w.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        XCTAssertGreaterThan(host.bounds.height, 50)
        let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        if let folder { try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/\(name).png")) }
    }
}
