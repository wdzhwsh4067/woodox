import AppKit
import Network
import XCTest
@testable import WoodoxCore

/// Runs a whole live session against a local server that speaks Qwen's protocol.
final class SessionTests: XCTestCase {
    func testDryRunSessionFindsTheButtonAndReportsBack() async throws {
        let server = try FakeQwen()
        let port = try await server.start()
        let shot = Shot(image: Self.chat(), bounds: CGRect(x: 0, y: 0, width: 1200, height: 800))
        _ = try Screen.read(shot.image) // first use is slow
        let wire = QwenWire(request: URLRequest(url: URL(string: "ws://127.0.0.1:\(port)")!))
        let session = Session(wire: wire, performer: Performer(act: false, capture: { shot }, approve: { _ in false }), update: { _ in })
        let audio = AsyncStream<Data> { out in
            let t = Task { while !Task.isCancelled { out.yield(Data(count: 3200)); try? await Task.sleep(for: .milliseconds(50)) } }
            out.onTermination = { _ in t.cancel() }
        }
        let run = Task { try await session.run(audio: audio) }
        await fulfillment(of: [server.gotResult], timeout: 15)
        run.cancel()
        XCTAssertEqual(server.types.first, "session.update")
        let sound = try XCTUnwrap(server.types.firstIndex(of: "input_audio_buffer.append"))
        let picture = try XCTUnwrap(server.types.firstIndex(of: "input_image_buffer.append"))
        XCTAssertLessThan(sound, picture)
        XCTAssertTrue(server.output.contains("dry run"), server.output)
        XCTAssertTrue(server.output.contains("发送"), server.output)
    }

    static func chat() -> CGImage {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 800, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1200, height: 800).fill()
        ("发送" as NSString).draw(at: NSPoint(x: 1000, y: 60), withAttributes: [.font: NSFont.systemFont(ofSize: 24), .foregroundColor: NSColor.black])
        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage!
    }
}

final class FakeQwen: @unchecked Sendable {
    let gotResult = XCTestExpectation(description: "tool result")
    private(set) var types: [String] = []
    private(set) var output = ""
    private let listener: NWListener
    private let queue = DispatchQueue(label: "fake")
    private var connection: NWConnection?
    private var asked = false

    init() throws {
        let p = NWParameters.tcp
        p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        let ws = NWProtocolWebSocket.Options()
        ws.maximumMessageSize = 4 << 20
        p.defaultProtocolStack.applicationProtocols.insert(ws, at: 0)
        listener = try NWListener(using: p)
    }

    func start() async throws -> UInt16 {
        listener.newConnectionHandler = { [self] c in connection = c; c.start(queue: queue); receive(c) }
        return try await withCheckedThrowingContinuation { k in
            listener.stateUpdateHandler = { [self] s in
                if case .ready = s { listener.stateUpdateHandler = nil; k.resume(returning: listener.port!.rawValue) }
                if case .failed(let e) = s { listener.stateUpdateHandler = nil; k.resume(throwing: e) }
            }
            listener.start(queue: queue)
        }
    }

    private func receive(_ c: NWConnection) {
        c.receiveMessage { [self] data, _, _, error in
            guard error == nil, let data, let m = try? JSONSerialization.jsonObject(with: data) as? JSON else { return }
            let type = m["type"] as? String ?? ""
            types.append(type)
            if type == "session.update" { send(c, ["type": "session.updated"]) }
            if type == "input_image_buffer.append", !asked {
                asked = true
                send(c, ["type": "response.done", "response": ["status": "completed", "output": [
                    ["type": "function_call", "call_id": "c1", "name": "click", "arguments": "{\"target\":\"send button\",\"text\":\"发送\"}"],
                ]]])
            }
            if let item = m["item"] as? JSON { output = item["output"] as? String ?? "" }
            if type == "response.create" { gotResult.fulfill() }
            receive(c)
        }
    }

    private func send(_ c: NWConnection, _ json: JSON) {
        let meta = NWProtocolWebSocket.Metadata(opcode: .text)
        c.send(content: try! JSONSerialization.data(withJSONObject: json),
               contentContext: .init(identifier: "m", metadata: [meta]), completion: .idempotent)
    }
}
