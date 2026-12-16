import AppKit
import YoDiveCore

/// One live connection: sound and screen go up, tool calls come back and run one at a time.
actor Session {
    let wire: any Wire
    let act: Bool
    private let capture: () async throws -> Shot
    private let socket: URLSessionWebSocketTask
    private var running: Task<Void, Never>?
    private var heardAudio = false
    private var cancelled: Set<String> = []

    init(wire: any Wire, act: Bool, capture: @escaping () async throws -> Shot = Screen.capture) {
        self.wire = wire
        self.act = act
        self.capture = capture
        socket = URLSession(configuration: .ephemeral).webSocketTask(with: wire.request)
        socket.maximumMessageSize = 16 << 20
    }

    func run(audio: AsyncStream<Data>) async throws {
        socket.resume()
        defer { socket.cancel(with: .normalClosure, reason: nil) }
        try await send(wire.setup())
        try await receive(audio)
    }

    private func receive(_ audio: AsyncStream<Data>) async throws {
        var feeds: [Task<Void, Never>] = []
        defer { feeds.forEach { $0.cancel() }; running?.cancel() }
        while true {
            let data: Data
            switch try await socket.receive() {
            case .data(let d): data = d
            case .string(let s): data = Data(s.utf8)
            @unknown default: continue
            }
            guard let message = try JSONSerialization.jsonObject(with: data) as? JSON else { continue }
            for event in wire.read(message) {
                switch event {
                case .ready:
                    guard feeds.isEmpty else { continue }
                    print(L("Ready. Say what you want. Press Esc to stop.", "准备好了，直接说。按 Esc 停止。"))
                    feeds = [Task { await self.feed(audio) }, Task { await self.watch() }]
                case .heard(let t): if !t.isEmpty { print("🎙 \(t)") }
                case .said(let t): print(t, terminator: ""); fflush(stdout)
                case .turnDone: print("")
                case .interrupted: running?.cancel()
                case .cancelled(let ids): cancelled.formUnion(ids); running?.cancel()
                case .failed(let m): throw Screen.Failure(description: m)
                case .calls(let calls):
                    let before = running
                    running = Task { await before?.value; await self.perform(calls) }
                }
            }
        }
    }

    private func feed(_ audio: AsyncStream<Data>) async {
        for await chunk in audio {
            if Task.isCancelled { return }
            try? await send(wire.audio(chunk))
            heardAudio = true
        }
    }

    private func watch() async {
        while !Task.isCancelled {
            // Qwen rejects a picture that arrives before any sound.
            if heardAudio { try? await sendFrame() }
            try? await Task.sleep(for: .seconds(1))
        }
    }

    private func sendFrame() async throws {
        let shot = try await capture()
        if let jpeg = Screen.jpeg(shot.image) { try await send(wire.frame(jpeg)) }
    }

    private func perform(_ calls: [ToolCall]) async {
        var results: [(call: ToolCall, output: String)] = []
        for call in calls {
            var output = "stopped: the user spoke"
            if !Task.isCancelled {
                do { output = try await perform(call) } catch is CancellationError {} catch { output = "failed: \(error)" }
            }
            print("→ \(call.name) \(call.args.map { "\($0)=\($1)" }.sorted().joined(separator: " ")): \(output)")
            results.append((call, output))
        }
        results.removeAll { cancelled.contains($0.call.id) }
        guard !results.isEmpty else { return }
        try? await Task.sleep(for: .milliseconds(250))
        try? await sendFrame() // Let the model see what its action did.
        for m in wire.results(results) { try? await send(m) }
    }

    private func perform(_ call: ToolCall) async throws -> String {
        let action = try Action.parse(name: call.name, args: call.args)
        var place: (point: CGPoint, label: String)?
        if case .click = action {
            switch try await locate(action) {
            case .success(let p): place = p
            case .failure(let e): return e.description
            }
        }
        let label = place?.label ?? ""
        guard act else { return "dry run: would have done it" + (label.isEmpty ? "" : " on “\(label)”") + ". Nothing changed; tell the user." }
        if action.needsConfirmation(label: label) {
            let what = "\(call.name) \(call.args.map { "\($0): \($1)" }.sorted().joined(separator: ", "))" + (label.isEmpty ? "" : "\n“\(label)”")
            guard await Hands.confirm(what) else { return "the user declined" }
            // The screen may have changed while the question was open.
            if case .click = action {
                guard case .success(let again) = try await locate(action), again.label == label else {
                    return "the screen changed; look again"
                }
                place = again
            }
        }
        try Task.checkCancellation()
        switch action {
        case .click(_, _, _, let double): try await Hands.click(place!.point, double: double)
        case .type(let text): try await Hands.type(text)
        case .press(let keys): Hands.press(keys)
        case .scroll(let n): Hands.scroll(n)
        case .openApp(let name): try Hands.open(name)
        }
        return "done" + (label.isEmpty ? "" : ", clicked “\(label)”")
    }

    private func locate(_ action: Action) async throws -> Result<(point: CGPoint, label: String), Screen.Failure> {
        guard case .click(_, let text, let hint, _) = action else { fatalError("only clicks have a place") }
        let shot = try await capture()
        switch Grounder.locate(text: text, hint: hint, in: try Screen.read(shot.image)) {
        case .found(let p, let label): return .success((shot.point(p), label))
        case .notFound: return .failure(.init(description: "that text is not on screen; look again or use x and y"))
        case .ambiguous(let boxes):
            let list = boxes.prefix(6).map { "“\($0.text)” at \(Int($0.center.x)),\(Int($0.center.y))" }.joined(separator: "; ")
            return .failure(.init(description: "several matches, add x and y: \(list)"))
        }
    }

    private func send(_ json: JSON) async throws {
        let data = try JSONSerialization.data(withJSONObject: json)
        try await socket.send(.string(String(decoding: data, as: UTF8.self)))
    }
}
