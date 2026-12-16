import AppKit
import YoDiveCore

setbuf(stdout, nil)

func fail(_ m: String) -> Never { fputs(m + "\n", stderr); exit(1) }
func mark(_ ok: Bool) -> String { ok ? "✅" : "❌" }

func makeWire(_ provider: String?) -> any Wire {
    let qwen = Secrets.get("DASHSCOPE_API_KEY"), workspace = Secrets.get("DASHSCOPE_WORKSPACE_ID")
    let gemini = Secrets.get("GEMINI_API_KEY")
    let model = ProcessInfo.processInfo.environment["YODIVE_MODEL"]
    switch provider ?? (qwen != nil ? "qwen" : "gemini") {
    case "qwen":
        guard let qwen, let workspace else { fail(L("Run: yodive key qwen", "请先运行：yodive key qwen")) }
        guard let w = QwenWire(key: qwen, workspace: workspace, model: model ?? "qwen3.8-omni-flash-realtime") else {
            fail(L("The workspace ID is not valid.", "业务空间 ID 格式不对。"))
        }
        return w
    case "gemini":
        guard let gemini else { fail(L("Run: yodive key gemini (or: yodive key qwen)", "请先运行：yodive key qwen（或 yodive key gemini）")) }
        return GeminiWire(key: gemini, model: model ?? "gemini-4-live")
    default: fail("--provider qwen | gemini")
    }
}

func ask(_ prompt: String) -> String {
    guard let p = getpass(prompt) else { return "" }
    return String(cString: p).trimmingCharacters(in: .whitespacesAndNewlines)
}

let usage = L("""
yodive: talk to your Mac and it does it.

  yodive key qwen|gemini     save your API key in the Keychain
  yodive doctor              check permissions and keys
  yodive do "click Send"     one plain command, no key, nothing leaves this Mac (add --act to do it)
  yodive live                listen and watch, but only say what it would do
  yodive live --act          really click and type
  yodive live --text "..."   type the request instead of speaking
  yodive see                 print the text it can read on your screen (stays on this Mac)

  --provider qwen|gemini       choose the model. Esc stops everything.
""", """
yodive：对着 Mac 说话，它来动手。

  yodive key qwen|gemini     把 API key 存进钥匙串
  yodive doctor              检查权限和 key
  yodive do "点发送"          执行一句简单命令，不用 key，不出本机（加 --act 才真的做）
  yodive live                边听边看，但只说会做什么，不真的动手
  yodive live --act          真的点击和打字
  yodive live --text "..."   用打字代替说话
  yodive see                 列出它在屏幕上认出的文字（不离开本机）

  --provider qwen|gemini       选模型。按 Esc 立刻停止。
""")

var args = Array(CommandLine.arguments.dropFirst())
func flag(_ name: String) -> Bool {
    guard let i = args.firstIndex(of: name) else { return false }
    args.remove(at: i)
    return true
}
func option(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name) else { return nil }
    guard i + 1 < args.count else { fail(usage) }
    let v = args[i + 1]
    args.removeSubrange(i...(i + 1))
    return v
}

let command = args.isEmpty ? "help" : args.removeFirst()

func show(_ update: Update) {
    switch update {
    case .ready: print(L("Ready. Say what you want. Press Esc to stop.", "准备好了，直接说。按 Esc 停止。"))
    case .hearing: break
    case .heard(let t): print("🎙 \(t)")
    case .said(let t): print(t, terminator: "")
    case .turnDone: print("")
    case .step(let call, let outcome): print("→ \(call.summary)\(outcome.forUser)")
    }
}

@MainActor func runCommand() async {
    switch command {
    case "key":
        switch args.first {
        case "qwen":
            let key = ask("DashScope API key: "), ws = ask(L("Workspace ID: ", "业务空间 ID："))
            guard !key.isEmpty, !ws.isEmpty, Secrets.set("DASHSCOPE_API_KEY", key), Secrets.set("DASHSCOPE_WORKSPACE_ID", ws) else { fail(L("Not saved.", "没有保存。")) }
        case "gemini":
            let key = ask("Gemini API key: ")
            guard !key.isEmpty, Secrets.set("GEMINI_API_KEY", key) else { fail(L("Not saved.", "没有保存。")) }
        default: fail(usage)
        }
        print(L("Saved in your Keychain.", "已存进钥匙串。"))
    case "doctor":
        print(mark(CGPreflightScreenCaptureAccess()), L("Screen Recording", "屏幕录制"))
        print(mark(AXIsProcessTrusted()), L("Accessibility (needed for --act)", "辅助功能（--act 需要）"))
        print(mark(await AudioSource.microphoneAllowed()), L("Microphone", "麦克风"))
        print(mark(Secrets.get("DASHSCOPE_API_KEY") != nil && Secrets.get("DASHSCOPE_WORKSPACE_ID") != nil), "Qwen key")
        print(mark(Secrets.get("GEMINI_API_KEY") != nil), "Gemini key")
        print(L("Grant permissions to your terminal app in System Settings > Privacy & Security, then restart it. One key is enough.",
                "在「系统设置 > 隐私与安全性」里给你的终端授权，然后重启终端。两个 key 有一个就行。"))
    case "see":
        guard CGRequestScreenCaptureAccess() else { fail(L("Screen Recording permission is missing.", "缺少屏幕录制权限。")) }
        do {
            let shot = try await Screen.capture()
            let start = Date()
            let boxes = try Screen.read(shot.image)
            for b in boxes { print("\(Int(b.center.x)),\(Int(b.center.y))\t\(b.text)") }
            print("\(boxes.count) / \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        } catch { fail("\(error)") }
    case "live":
        let act = flag("--act"), text = option("--text"), provider = option("--provider")
        guard args.isEmpty else { fail(usage) }
        let wire = makeWire(provider)
        guard CGRequestScreenCaptureAccess() else { fail(L("Screen Recording permission is missing.", "缺少屏幕录制权限。")) }
        if act, !AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) {
            fail(L("Accessibility permission is missing.", "缺少辅助功能权限。"))
        }
        if text == nil {
            guard await AudioSource.microphoneAllowed() else { fail(L("Microphone permission is missing.", "缺少麦克风权限。")) }
        }
        print(L("Your whole main screen and your voice are sent to \(wire.name) while this runs.",
                "运行期间，整个主屏幕和你的声音会发送给 \(wire.name)。"))
        // macOS prepares its text recognizer on first use, which takes a few seconds.
        print(L("Preparing…", "准备中……"))
        do { _ = try await Task.detached { try Screen.read(try await Screen.capture().image) }.value } catch { fail("\(error)") }
        let mic = AudioSource()
        let audio: AsyncStream<Data>
        do { audio = try text.map(AudioSource.spoken) ?? mic.microphone() } catch { fail("\(error)") }
        // A separate thread, so Esc works even while something else is busy.
        Thread.detachNewThread {
            while true {
                if CGEventSource.keyState(.hidSystemState, key: 53) { print(L("\nStopped.", "\n已停止。")); _exit(0) }
                usleep(15_000)
            }
        }
        do {
            try await Session(wire: wire, performer: Performer(act: act, approve: Hands.confirm), update: show).run(audio: audio)
        } catch { fail("\(error)") }
    case "do":
        let act = flag("--act")
        guard args.count == 1 else { fail(usage) }
        guard LocalCommand.parse(args[0]) != nil else { fail(L("Try ", "可以说") + LocalCommand.examples) }
        guard CGRequestScreenCaptureAccess() else { fail(L("Screen Recording permission is missing.", "缺少屏幕录制权限。")) }
        if act, !AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) {
            fail(L("Accessibility permission is missing.", "缺少辅助功能权限。"))
        }
        await LocalSession(performer: Performer(act: act, approve: Hands.confirm), update: show).run(text: args[0])
    default:
        print(usage)
    }
}

// The run loop owns the main thread, so confirmation dialogs can open while a session runs.
NSApplication.shared.setActivationPolicy(.accessory)
Task { @MainActor in
    await runCommand()
    exit(0)
}
NSApplication.shared.run()
