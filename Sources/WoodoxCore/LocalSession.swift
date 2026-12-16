import AVFoundation
import Speech

/// Plain commands with nothing leaving the Mac: speech, screen reading and understanding all run here. No key.
public actor LocalSession: Engine {
    private let performer: Performer
    private let update: (Update) -> Void
    private let recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var turn = 0
    private var partial = ""
    private var changed = Date()
    private var failures = 0
    private var problem: Error?
    private var hints: [String] = []
    private var running: [Task<Void, Never>] = []
    /// A click that matched several places, waiting for "the second one".
    private var choosing: (call: ToolCall, boxes: [TextBox])?

    public init(performer: Performer, update: @escaping (Update) -> Void) {
        self.performer = performer
        self.update = update
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: chinese ? "zh-CN" : "en-US"))
    }

    public static func speechAllowed() async -> Bool {
        await withCheckedContinuation { k in SFSpeechRecognizer.requestAuthorization { k.resume(returning: $0 == .authorized) } }
    }
    public static var speechGranted: Bool { SFSpeechRecognizer.authorizationStatus() == .authorized }

    public func run(audio: AsyncStream<Data>) async throws {
        guard let recognizer, recognizer.supportsOnDeviceRecognition else {
            throw Screen.Failure(description: L("This Mac has no on-device speech recognition for your language. Turn on Dictation in System Settings > Keyboard.",
                                                "这台 Mac 还没有本机语音识别，请在「系统设置 > 键盘」打开「听写」。"))
        }
        defer { stop() }
        await readHints()
        listen()
        update(.ready)
        for await chunk in audio {
            try Task.checkCancellation()
            if let problem { throw problem }
            if request == nil { listen() }
            if let buffer = Self.buffer(chunk) { request?.append(buffer) }
            // A short pause ends the phrase.
            if !partial.isEmpty, Date().timeIntervalSince(changed) > 0.9 {
                let phrase = partial
                listen()
                handle(phrase)
            }
        }
    }

    /// One typed request, carried out before this returns.
    public func run(text: String) async { handle(text); await running.last?.value }

    public func stop() {
        stopWork()
        turn += 1
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
    }

    private func stopWork() {
        running.forEach { $0.cancel() }
        running = Array(running.suffix(1))
    }

    // MARK: Understanding

    private func handle(_ phrase: String) {
        update(.heard(phrase))
        if LocalCommand.isStop(phrase) {
            choosing = nil
            stopWork()
            update(.said(L("Stopped.", "已停止。")))
            return
        }
        var calls = LocalCommand.parse(phrase)
        if let c = choosing, let n = LocalCommand.ordinal(phrase), n <= c.boxes.count {
            let p = c.boxes[n - 1].center
            calls = [ToolCall(id: c.call.id, name: c.call.name, args: c.call.args.merging(["x": p.x, "y": p.y]) { $1 })]
        }
        choosing = nil
        guard let calls else {
            update(.said(L("Try ", "可以说") + LocalCommand.examples))
            return
        }
        let before = running.last
        running.append(Task { await before?.value; await self.perform(calls) })
    }

    private func perform(_ calls: [ToolCall]) async {
        for call in calls {
            var outcome = await performer.perform(call)
            // Give an app or menu that was just opened a moment to show up.
            var tries = performer.act && call.id != "0" ? 5 : 0
            while outcome == .notFound, tries > 0, !Task.isCancelled {
                tries -= 1
                try? await Task.sleep(for: .seconds(1))
                outcome = await performer.perform(call)
            }
            if case .ambiguous(let boxes) = outcome {
                let ordered = boxes.sorted { abs($0.center.y - $1.center.y) > 10 ? $0.center.y < $1.center.y : $0.center.x < $1.center.x }
                choosing = (call, ordered)
                update(.step(call, outcome))
                update(.said(L("Which one? Say “first”, “second”… counting from the top.", "要哪一个？从上往下数，说「第一个」「第二个」。")))
                return
            }
            update(.step(call, outcome))
            switch outcome {
            case .practice: continue
            case .done: try? await Task.sleep(for: .milliseconds(300))
            default: return
            }
        }
        update(.turnDone)
        await readHints()
        if request != nil, partial.isEmpty { listen() }
    }

    // MARK: Listening

    /// Words on screen are what people are about to say, so recognition is told to expect them.
    private func readHints() async {
        guard let shot = try? await performer.capture(), let boxes = try? Screen.read(shot.image) else { return }
        hints = Array(Set(boxes.map(\.text).filter { $0.count <= 20 })).prefix(80).map { $0 }
    }

    private func listen() {
        request?.endAudio()
        task?.cancel()
        turn += 1
        partial = ""
        let r = SFSpeechAudioBufferRecognitionRequest()
        r.requiresOnDeviceRecognition = true
        r.shouldReportPartialResults = true
        r.taskHint = .search
        r.contextualStrings = hints
        request = r
        let mine = turn
        task = recognizer?.recognitionTask(with: r) { @Sendable result, error in
            let text = result?.bestTranscription.formattedString
            Task { await self.heard(text, error, mine) }
        }
    }

    private func heard(_ text: String?, _ error: Error?, _ from: Int) {
        guard from == turn else { return }
        if let text, text != partial {
            partial = text
            changed = Date()
            failures = 0
            if !text.isEmpty { update(.hearing(text)) }
        }
        guard let error else { return }
        if !partial.isEmpty { changed = .distantPast; return } // finish the phrase with what it has
        request = nil // a quiet room ends a request; the next sound starts a new one
        failures += (error as NSError).code == 1110 ? 0 : 1 // 1110: no speech
        if failures >= 5 { problem = error }
    }

    static func buffer(_ pcm: Data) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(pcm.count / 2)
        guard frames > 0, let b = AVAudioPCMBuffer(pcmFormat: AudioSource.format, frameCapacity: frames) else { return nil }
        b.frameLength = frames
        pcm.copyBytes(to: UnsafeMutableRawBufferPointer(start: b.int16ChannelData![0], count: Int(frames) * 2))
        return b
    }
}
