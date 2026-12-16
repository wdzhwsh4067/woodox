import AppKit
import YoDiveCore

/// Everything the windows show, and the one live session behind them.
@MainActor final class AppModel: ObservableObject {
    enum Phase: Equatable { case idle, preparing, listening, working, failed(String) }

    @Published var phase: Phase = .idle
    @Published var heard = ""
    @Published var said = ""
    @Published var step = ""
    @Published var level: Float = 0
    @Published var question: String?
    @Published var provider: String { didSet { defaults.set(provider, forKey: "provider") } }
    @Published var act: Bool { didSet { defaults.set(act, forKey: "act"); if act != oldValue { stop() } } }

    var onActiveChange: (Bool) -> Void = { _ in }
    var openSettings: () -> Void = {}

    private let defaults: UserDefaults
    private var run: Task<Void, Never>?
    private var session: (any Engine)?
    private var mic: AudioSource?
    private var answer: CheckedContinuation<Bool, Never>?
    private var newTurn = true

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        provider = defaults.string(forKey: "provider") ?? "local"
        act = defaults.bool(forKey: "act")
    }

    var active: Bool { run != nil }

    static func wire(for provider: String) -> (any Wire)? {
        if provider == "local" { return nil }
        if provider == "qwen" {
            guard let k = Secrets.get("DASHSCOPE_API_KEY"), let w = Secrets.get("DASHSCOPE_WORKSPACE_ID") else { return nil }
            return QwenWire(key: k, workspace: w)
        }
        return Secrets.get("GEMINI_API_KEY").map { GeminiWire(key: $0) }
    }

    /// Plain commands on this Mac need no key.
    static func hasKey(_ provider: String) -> Bool { provider == "local" || wire(for: provider) != nil }

    func toggle() { active ? stop() : start() }

    func start() {
        guard run == nil else { return }
        guard Self.hasKey(provider), CGPreflightScreenCaptureAccess(), !act || AXIsProcessTrusted() else {
            openSettings()
            return
        }
        heard = ""; said = ""; step = ""; newTurn = true
        phase = .preparing
        run = Task { [act, provider] in
            do {
                guard await AudioSource.microphoneAllowed() else {
                    throw Screen.Failure(description: L("Microphone permission is missing.", "缺少麦克风权限。"))
                }
                if provider == "local", !(await LocalSession.speechAllowed()) {
                    throw Screen.Failure(description: L("Speech Recognition permission is missing.", "缺少语音识别权限。"))
                }
                // macOS prepares its text recognizer the first time, which can take most of a minute.
                _ = try await Task.detached { try Screen.read(try await Screen.capture().image) }.value
                try Task.checkCancellation()
                let performer = Performer(act: act, approve: { await self.ask($0) })
                let update: (Update) -> Void = { u in Task { @MainActor in self.show(u) } }
                let session: any Engine = Self.wire(for: provider).map { Session(wire: $0, performer: performer, update: update) }
                    ?? LocalSession(performer: performer, update: update)
                let mic = AudioSource()
                mic.onLevel = { l in Task { @MainActor in if self.active { self.level = l } } }
                self.session = session
                self.mic = mic
                try await session.run(audio: try mic.microphone())
                if !Task.isCancelled { finish(nil) }
            } catch {
                if !Task.isCancelled { finish((error as? Screen.Failure)?.description ?? error.localizedDescription) }
            }
        }
        onActiveChange(true)
        watchEscape()
    }

    func stop() {
        guard let run else { return }
        run.cancel()
        finish(nil)
    }

    private func finish(_ problem: String?) {
        reply(false)
        mic?.stop()
        if let session { Task { await session.stop() } }
        mic = nil; session = nil; run = nil; level = 0
        phase = problem.map(Phase.failed) ?? .idle
        onActiveChange(false)
    }

    private func watchEscape() {
        Task {
            while active {
                if CGEventSource.keyState(.hidSystemState, key: 53) { stop(); return }
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    func show(_ update: Update) {
        switch update {
        case .ready: if active { phase = .listening }
        case .heard(let t): heard = t; said = ""; step = ""; newTurn = true
        case .said(let t): said = newTurn ? t : said + t; newTurn = false
        case .turnDone: if active { phase = .listening }; newTurn = true
        case .step(let call, let outcome): step = call.summary + outcome.forUser; if active { phase = .working }
        }
    }

    // MARK: Approval

    func ask(_ what: String) async -> Bool {
        reply(false)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { k in
                if Task.isCancelled || !active { k.resume(returning: false); return }
                question = what
                answer = k
            }
        } onCancel: {
            Task { @MainActor in self.reply(false) }
        }
    }

    func reply(_ ok: Bool) {
        question = nil
        let k = answer
        answer = nil
        k?.resume(returning: ok)
    }
}
