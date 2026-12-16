import SwiftUI
import XCTest
@testable import WoodoxApp
@testable import WoodoxCore

@MainActor final class AppTests: XCTestCase {
    func model() -> AppModel {
        let name = "woodox-tests"
        UserDefaults().removePersistentDomain(forName: name)
        return AppModel(defaults: UserDefaults(suiteName: name)!)
    }

    func testCommandQQuitsAndCommandWCloses() {
        let items = AppDelegate.makeMainMenu().items.flatMap { $0.submenu?.items ?? [] }
        XCTAssertEqual(items.first { $0.keyEquivalent == "q" }?.action, #selector(NSApplication.terminate(_:)))
        XCTAssertEqual(items.first { $0.keyEquivalent == "w" }?.action, #selector(NSWindow.performClose(_:)))
    }

    func testSaysWhatIsMissing() {
        XCTAssertNil(AppModel.missing(key: true, screen: true, control: true))
        XCTAssertEqual(Set([AppModel.missing(key: false, screen: true, control: true), AppModel.missing(key: true, screen: false, control: true),
                            AppModel.missing(key: true, screen: true, control: false)].compactMap { $0 }).count, 3)
    }

    func testStartsInPracticeModeWithoutAKey() {
        XCTAssertFalse(model().act)
        XCTAssertTrue(AppModel.hasKey(model().provider))
    }

    func testApprovalIsRefusedWhenNothingIsRunning() async {
        let ok = await model().ask("press return")
        XCTAssertFalse(ok)
    }

    func testCaptionsFollowTheConversation() {
        let m = model()
        m.show(.hearing("打开"))
        XCTAssertEqual(m.heard, "打开")
        m.show(.heard("打开微信"))
        m.show(.step(ToolCall(id: "1", name: "open_app", args: ["name": "WeChat"]), .done(label: "")))
        XCTAssertTrue(m.step.hasSuffix("WeChat"))
        m.show(.said("好")); m.show(.said("了"))
        XCTAssertEqual(m.said, "好了")
        m.show(.turnDone); m.show(.said("新的"))
        XCTAssertEqual(m.said, "新的")
        m.show(.step(ToolCall(id: "1", name: "press", args: ["keys": "return"]), .practice(label: "")))
        XCTAssertTrue(m.step.hasSuffix(Outcome.practice(label: "").forUser))
    }

    /// Set WOODOX_RENDER to a folder to save pictures of the real windows.
    func testWindowsDraw() throws {
        let out = ProcessInfo.processInfo.environment["WOODOX_RENDER"]
        if let out { Brand.logo = NSImage(contentsOfFile: out + "/logo.png") }
        let m = model()
        m.phase = .listening; m.level = 0.3
        try draw(Image(nsImage: AppDelegate.menuIcon).resizable().frame(width: 180, height: 180).foregroundStyle(.black), out, "menu-icon")
        try draw(BarView(model: m), out, "ready")
        m.phase = .failed(AppModel.missing(key: true, screen: true, control: false)!); m.level = 0
        try draw(BarView(model: m), out, "blocked")
        m.phase = .listening; m.level = 0.7; m.heard = L("Message Mom that I'll call this weekend", "给妈妈发消息，说我周末打电话")
        m.step = L("Type I'll call you this weekend", "输入 我周末给你打电话")
        try draw(BarView(model: m), out, "bar")
        m.question = ToolCall(id: "1", name: "press", args: ["keys": "return"]).summary + "\n" + L("This may send or submit.", "这一步可能会发送或提交。")
        try draw(BarView(model: m), out, "ask")
        try draw(SettingsView(model: m), out, "settings")
        m.provider = chinese ? "qwen" : "gemini"
        try draw(SettingsView(model: m), out, "settings-key")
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
