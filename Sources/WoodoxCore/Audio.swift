import AVFoundation

/// Audio as 16 kHz mono PCM16, in real time: the microphone, or a typed request spoken by macOS.
public final class AudioSource {
    private let engine = AVAudioEngine()
    /// Loudness from 0 to 1, for drawing. Called on the audio thread.
    public var onLevel: (@Sendable (Float) -> Void)?

    public init() {}

    public func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    static let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true)!

    public static var microphoneGranted: Bool { AVCaptureDevice.authorizationStatus(for: .audio) == .authorized }
    public static func microphoneAllowed() async -> Bool { await AVCaptureDevice.requestAccess(for: .audio) }

    public func microphone() throws -> AsyncStream<Data> {
        let input = engine.inputNode
        let from = input.outputFormat(forBus: 0)
        guard from.sampleRate > 0, let converter = AVAudioConverter(from: from, to: Self.format) else {
            throw CocoaError(.featureUnsupported)
        }
        let (stream, out) = AsyncStream<Data>.makeStream(bufferingPolicy: .bufferingNewest(50))
        input.installTap(onBus: 0, bufferSize: 2048, format: from) { [weak self] buffer, _ in
            let capacity = AVAudioFrameCount(Double(buffer.frameLength) * 16000 / from.sampleRate) + 32
            guard let converted = AVAudioPCMBuffer(pcmFormat: Self.format, frameCapacity: capacity) else { return }
            var given = false
            converter.convert(to: converted, error: nil) { _, status in
                status.pointee = given ? .noDataNow : .haveData
                defer { given = true }
                return given ? nil : buffer
            }
            if converted.frameLength > 0, let p = converted.int16ChannelData {
                let n = Int(converted.frameLength)
                if let onLevel = self?.onLevel {
                    let sum = (0..<n).reduce(Float(0)) { $0 + pow(Float(p[0][$1]) / 32768, 2) }
                    onLevel(min(1, sqrt(sum / Float(n)) * 8))
                }
                out.yield(Data(bytes: p[0], count: n * 2))
            }
        }
        engine.prepare()
        try engine.start()
        return stream
    }

    /// Realtime models take speech, so a typed request is spoken to a file on this Mac and streamed.
    public static func spoken(_ text: String) throws -> AsyncStream<Data> {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: file) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        let han = text.range(of: "\\p{Han}", options: .regularExpression) != nil
        p.arguments = (han ? ["-v", "Tingting"] : []) + ["-o", file.path, "--data-format=LEI16@16000", "--", text]
        try p.run()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw CocoaError(.fileReadUnknown) }
        let audio = try AVAudioFile(forReading: file, commonFormat: .pcmFormatInt16, interleaved: true)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: AVAudioFrameCount(audio.length)) else {
            throw CocoaError(.fileReadUnknown)
        }
        try audio.read(into: buffer)
        let pcm = Data(bytes: buffer.int16ChannelData![0], count: Int(buffer.frameLength) * 2)
        return AsyncStream { out in
            let task = Task {
                var i = 0
                let step = 3200 // 100 ms
                while !Task.isCancelled {
                    // Silence after the request lets the model hear that it ended.
                    out.yield(i < pcm.count ? pcm.subdata(in: i..<min(i + step, pcm.count)) : Data(count: step))
                    i += step
                    try? await Task.sleep(for: .milliseconds(100))
                }
            }
            out.onTermination = { _ in task.cancel() }
        }
    }
}
