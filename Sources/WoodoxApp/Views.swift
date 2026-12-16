import SwiftUI
import WoodoxCore

enum Brand {
    static let ink = Color(red: 0.08, green: 0.13, blue: 0.24)
    static let paper = Color(red: 1, green: 0.99, blue: 0.97)
    static let red = Color(red: 1, green: 0.29, blue: 0.17)
    static let yellow = Color(red: 1, green: 0.77, blue: 0.24)
    static let green = Color(red: 0.5, green: 0.89, blue: 0.74)
    static let sky = Color(red: 0.81, green: 0.92, blue: 1)
    static var logo = Bundle.main.image(forResource: "logo")
}

struct Pill: ButtonStyle {
    var fill = Color.white
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(Brand.ink)
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 12).fill(fill).overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Brand.ink, lineWidth: 2)))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The bar at the bottom of the screen: what it heard, what it is doing, and the approval question.
struct BarView: View {
    @ObservedObject var model: AppModel

    var title: String {
        switch model.phase {
        case .preparing: return L("Getting ready…", "准备中……")
        case .failed(let m): return m
        case .idle: return L("Stopped", "已停止")
        default:
            if !model.said.isEmpty { return model.said }
            return model.heard.isEmpty ? L("I'm listening. Speak now", "我在听，请说话") : model.heard
        }
    }
    var detail: String {
        if case .preparing = model.phase { return L("The first time takes a few seconds", "第一次要等几秒") }
        if case .failed = model.phase { return "" }
        if !model.step.isEmpty { return model.step }
        if model.heard.isEmpty, model.said.isEmpty { return L("Try “open Notes”. Esc stops.", "比如「打开备忘录」。按 Esc 停止。") }
        return model.act ? L("Esc stops everything", "按 Esc 立刻停止") : L("Practice mode: it won't touch anything", "演练模式：只说不做")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let q = model.question {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L("Allow this?", "允许这一步吗？")).font(.system(size: 17, weight: .heavy, design: .rounded))
                    Text(q).font(.system(size: 13, weight: .medium, design: .rounded)).lineLimit(4).fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button(L("Don't allow", "不允许")) { model.reply(false) }.buttonStyle(Pill())
                        Button(L("Allow", "允许")) { model.reply(true) }.buttonStyle(Pill(fill: Brand.yellow))
                    }
                }
                .padding(.horizontal, 22).padding(.top, 18).padding(.bottom, 4)
            }
            HStack(spacing: 14) {
                if let logo = Brand.logo {
                    Image(nsImage: logo).resizable().scaledToFit().frame(width: 38, height: 38)
                }
                Meter(level: model.level)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).lineLimit(2)
                    if !detail.isEmpty {
                        Text(detail).font(.system(size: 12, weight: .medium, design: .rounded)).opacity(0.7).lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if model.active {
                    Button(L("Stop", "停止")) { model.stop() }.buttonStyle(Pill())
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 13)
        }
        .foregroundStyle(Brand.ink)
        .frame(width: 560)
        .background(RoundedRectangle(cornerRadius: 24).fill(Brand.paper)
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Brand.ink, lineWidth: 3)))
        .background(RoundedRectangle(cornerRadius: 24).fill(Brand.ink).offset(y: 6))
        .padding(.bottom, 8)
        .environment(\.colorScheme, .light)
    }
}

struct Meter: View {
    let level: Float
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<5) { i in
                Capsule().fill(Brand.red).frame(width: 5, height: 7 + 22 * CGFloat(level) * [0.5, 0.8, 1, 0.7, 0.45][i])
            }
        }
        .frame(height: 30)
        .animation(.easeOut(duration: 0.12), value: level)
        .accessibilityHidden(true)
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @State private var key = ""
    @State private var workspace = ""
    @State private var saved = false
    @State private var problem = ""
    @State private var screen = false
    @State private var control = false
    @State private var mic = false
    @State private var speech = false

    func refresh() {
        saved = AppModel.hasKey(model.provider)
        speech = LocalSession.speechGranted
        screen = CGPreflightScreenCaptureAccess()
        control = AXIsProcessTrusted()
        mic = AudioSource.microphoneGranted
    }

    func save() {
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines), w = workspace.trimmingCharacters(in: .whitespacesAndNewlines)
        var ok = !k.isEmpty
        if model.provider == "qwen" {
            ok = ok && QwenWire(key: k, workspace: w) != nil && Secrets.set("DASHSCOPE_API_KEY", k) && Secrets.set("DASHSCOPE_WORKSPACE_ID", w)
        } else {
            ok = ok && Secrets.set("GEMINI_API_KEY", k)
        }
        problem = ok ? "" : L("Not saved. Check the key and workspace ID.", "没有保存，请检查 key 和业务空间 ID。")
        if ok { key = ""; workspace = "" }
        refresh()
    }

    static func openPrivacy(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)")!)
    }

    /// macOS ties a permission to one exact build, so after an update the old entry looks on but does nothing.
    /// Remove our own old entry once per version, so the next yes counts for this build.
    static func clearOldEntry(_ service: String) {
        let id = Bundle.main.bundleIdentifier ?? "", version = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        let key = "cleared-\(service)"
        guard !id.isEmpty, UserDefaults.standard.string(forKey: key) != version else { return }
        UserDefaults.standard.set(version, forKey: key)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        p.arguments = ["reset", service, id]
        if (try? p.run()) != nil { p.waitUntilExit() }
    }

    static func reopen() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.1; done; exec /usr/bin/open \"$2\"", "sh",
                       "\(getpid())", Bundle.main.bundlePath]
        if (try? p.run()) != nil { NSApp.terminate(nil) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                if let logo = Brand.logo { Image(nsImage: logo).resizable().scaledToFit().frame(width: 58, height: 58) }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Woodox 木牛").font(.system(size: 24, weight: .heavy, design: .rounded))
                    Text(L("Press Control + Option + Y (⌃⌥Y), then speak.", "按 Control + Option + Y（⌃⌥Y），然后直接说。")).font(.system(size: 13, weight: .medium, design: .rounded))
                }
            }
            card(L("1. Model", "1. 模型"), done: saved) {
                Picker("", selection: $model.provider) {
                    Text(L("On this Mac", "本机")).tag("local")
                    Text(L("Qwen", "通义千问")).tag("qwen")
                    Text("Gemini Live").tag("gemini")
                }.pickerStyle(.segmented).labelsHidden()
                if model.provider == "local" {
                    Text(L("No key, free, and nothing leaves your Mac. For plain commands:", "不用 key，免费，什么都不会离开你的 Mac。适合简单命令："))
                        .font(.system(size: 13, weight: .medium, design: .rounded)).fixedSize(horizontal: false, vertical: true)
                    Text(LocalCommand.examples).font(.caption).fixedSize(horizontal: false, vertical: true)
                } else {
                    SecureField(saved ? L("Key saved. Enter a new one to replace it", "key 已保存，输入新的可替换") : "API key", text: $key)
                    if model.provider == "qwen" { TextField(L("Workspace ID", "业务空间 ID"), text: $workspace) }
                    HStack {
                        Button(L("Save in Keychain", "存进钥匙串"), action: save).buttonStyle(Pill(fill: Brand.yellow)).disabled(key.isEmpty)
                        Link(L("Get a key", "获取 key"), destination: URL(string: model.provider == "qwen"
                            ? "https://bailian.console.aliyun.com/" : "https://aistudio.google.com/apikey")!)
                    }
                    if !problem.isEmpty { Text(problem).foregroundStyle(.red) }
                }
            }
            card(L("2. Permissions", "2. 权限"), done: screen && mic && (speech || model.provider != "local") && (control || !model.act)) {
                permission(L("Screen Recording, to see", "屏幕录制：用来看"), screen) { Self.clearOldEntry("ScreenCapture"); if !CGRequestScreenCaptureAccess() { Self.openPrivacy("ScreenCapture") } }
                permission(L("Microphone, to listen", "麦克风：用来听"), mic) {
                    Task { if !(await AudioSource.microphoneAllowed()) { Self.openPrivacy("Microphone") }; refresh() }
                }
                if model.provider == "local" {
                    permission(L("Speech Recognition, to understand", "语音识别：用来听懂"), speech) {
                        Task { if !(await LocalSession.speechAllowed()) { Self.openPrivacy("SpeechRecognition") }; refresh() }
                    }
                }
                permission(L("Accessibility, to click and type", "辅助功能：用来点击和打字"), control) {
                    Self.clearOldEntry("Accessibility")
                    // Puts Woodox in the list, so there is only a switch to turn on.
                    _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
                }
                HStack {
                    Text(L("Turned one on but it still says Allow? Reopen Woodox.", "开关已打开，这里却没变？请重新打开木牛。"))
                        .font(.caption).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button(L("Reopen", "重新打开"), action: Self.reopen).buttonStyle(Pill())
                }
            }
            card(L("3. How far it goes", "3. 让它做到哪一步"), done: true) {
                Picker("", selection: $model.act) {
                    Text(L("Practice: only say it", "演练：只说不做")).tag(false)
                    Text(L("Really do it", "真的动手")).tag(true)
                }.pickerStyle(.segmented).labelsHidden()
                Text(L("It asks first when a step looks like sending, deleting or paying. It can miss some, so keep an eye on it.",
                       "像是发送、删除、付款的步骤会先问你。它可能漏判，请看着它。")).font(.caption).fixedSize(horizontal: false, vertical: true)
            }
            Button(model.active ? L("Stop", "停止") : L("Start talking", "开始说话")) { model.toggle() }
                .buttonStyle(Pill(fill: Brand.yellow))
            Text(model.provider == "local"
                ? L("Your voice and screen stay on this Mac.", "你的声音和屏幕都留在这台 Mac 上。")
                : L("While it runs, your main screen and voice go to the model you chose, and nowhere else.",
                    "运行期间，主屏幕和你的声音会发给你选的模型，不会发到别处。")).font(.caption)
        }
        .textFieldStyle(.roundedBorder)
        .foregroundStyle(Brand.ink)
        .padding(24)
        .frame(width: 460)
        .background(Brand.sky)
        .environment(\.colorScheme, .light)
        .onAppear(perform: refresh)
        .onChange(of: model.provider) { refresh() }
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in refresh() }
    }

    func card(_ title: String, done: Bool, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title).font(.system(size: 15, weight: .heavy, design: .rounded))
                Spacer()
                if done { Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.ink, Brand.green).accessibilityLabel(L("Done", "已完成")) }
            }
            content()
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Brand.paper).overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Brand.ink, lineWidth: 2)))
    }

    func permission(_ name: String, _ ok: Bool, _ action: @escaping () -> Void) -> some View {
        HStack {
            Text(name).font(.system(size: 13, weight: .medium, design: .rounded))
            Spacer()
            if ok { Text(L("Allowed", "已允许")).font(.system(size: 13, weight: .bold, design: .rounded)) }
            else { Button(L("Allow…", "去允许…"), action: action).buttonStyle(Pill()) }
        }.frame(height: 30)
    }
}
