import AppKit

/// What a running mode tells the window or terminal in front of it.
public enum Update {
    case ready
    /// Words so far, while the person is still talking.
    case hearing(String)
    case heard(String)
    case said(String)
    case turnDone
    case step(ToolCall, Outcome)
}

/// Something that listens and acts until it is stopped.
public protocol Engine: Actor {
    func run(audio: AsyncStream<Data>) async throws
    func stop()
}

/// One live connection: sound and screen go up, tool calls come back and run one at a time.
public actor Session: Engine {
    let wire: any Wire
    private let performer: Performer
    private let update: (Update) -> Void
    private let socket: URLSessionWebSocketTask
    /// Work in progress, oldest first. Each waits for the one before it.
    private var running: [Task<Void, Never>] = []
    private var heardAudio = false
    private var cancelled: Set<String> = []

    public init(wire: any Wire, performer: Performer, update: @escaping (Update) -> Void) {
        self.wire = wire
        self.performer = performer
        self.update = update
        socket = URLSession(configuration: .ephemeral).webSocketTask(with: wire.request)
        socket.maximumMessageSize = 16 << 20
    }

    public func run(audio: AsyncStream<Data>) async throws {
        socket.resume()
        defer { stop() }
        try await send(wire.setup())
        try await receive(audio)
    }

    public func stop() {
        stopWork()
        socket.cancel(with: .normalClosure, reason: nil)
    }

    private func stopWork() {
        running.forEach { $0.cancel() }
        running = Array(running.suffix(1)) // the next task still waits for this one to wind down
    }

    private func receive(_ audio: AsyncStream<Data>) async throws {
        var feeds: [Task<Void, Never>] = []
        defer { feeds.forEach { $0.cancel() } }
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
                    update(.ready)
                    feeds = [Task { await self.feed(audio) }, Task { await self.watch() }]
                case .heard(let t): if !t.isEmpty { update(.heard(t)) }
                case .said(let t): update(.said(t))
                case .turnDone: update(.turnDone)
                case .interrupted: stopWork()
                case .cancelled(let ids): cancelled.formUnion(ids); stopWork()
                case .failed(let m): throw Screen.Failure(description: m)
                case .calls(let calls):
                    let before = running.last
                    running.append(Task { await before?.value; await self.perform(calls) })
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
        let shot = try await performer.capture()
        if let jpeg = Screen.jpeg(shot.image) { try await send(wire.frame(jpeg)) }
    }

    private func perform(_ calls: [ToolCall]) async {
        var results: [(call: ToolCall, output: String)] = []
        for call in calls {
            let outcome = await performer.perform(call)
            update(.step(call, outcome))
            results.append((call, outcome.forModel))
        }
        results.removeAll { cancelled.contains($0.call.id) }
        guard !results.isEmpty else { return }
        try? await Task.sleep(for: .milliseconds(250))
        try? await sendFrame() // Let the model see what its action did.
        for m in wire.results(results) { try? await send(m) }
    }

    private func send(_ json: JSON) async throws {
        let data = try JSONSerialization.data(withJSONObject: json)
        try await socket.send(.string(String(decoding: data, as: UTF8.self)))
    }
}
