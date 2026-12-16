import AppKit
import ScreenCaptureKit
import Vision

public struct Shot {
    public let image: CGImage
    /// The captured display in global points, used to turn 0...1000 into a click position.
    public let bounds: CGRect

    public init(image: CGImage, bounds: CGRect) {
        self.image = image
        self.bounds = bounds
    }

    public func point(_ p: CGPoint) -> CGPoint {
        CGPoint(x: bounds.minX + p.x / 1000 * bounds.width, y: bounds.minY + p.y / 1000 * bounds.height)
    }
}

public enum Screen {
    public struct Failure: Error, CustomStringConvertible {
        public let description: String
        public init(description: String) { self.description = description }
    }

    public static func capture() async throws -> Shot {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first(where: { $0.displayID == CGMainDisplayID() }) else {
            throw Failure(description: "no main display")
        }
        // Leave Woodox's own windows out, or it would read its own captions as buttons.
        let own = content.applications.filter { $0.processID == getpid() }
        let filter = SCContentFilter(display: display, excludingApplications: own, exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.width = Int(filter.contentRect.width * CGFloat(filter.pointPixelScale))
        config.height = Int(filter.contentRect.height * CGFloat(filter.pointPixelScale))
        config.showsCursor = true
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return Shot(image: image, bounds: CGDisplayBounds(display.displayID))
    }

    /// A JPEG small enough for realtime models (Qwen takes 256 KB of base64, about 190 KB raw).
    public static func jpeg(_ image: CGImage, maxEdge: CGFloat = 1280, maxBytes: Int = 190_000) -> Data? {
        let scale = min(1, maxEdge / CGFloat(max(image.width, image.height)))
        let w = Int(CGFloat(image.width) * scale), h = Int(CGFloat(image.height) * scale)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let small = ctx.makeImage() else { return nil }
        let rep = NSBitmapImageRep(cgImage: small)
        for quality in [0.8, 0.6, 0.4, 0.2] {
            if let d = rep.representation(using: .jpeg, properties: [.compressionFactor: quality]), d.count <= maxBytes { return d }
        }
        return nil
    }

    /// All text on screen, recognized on this Mac.
    public static func read(_ image: CGImage) throws -> [TextBox] {
        let request = VNRecognizeTextRequest()
        // Revision 3 makes macOS compile a model for each new app, about 35 s, and can then fail until the app restarts.
        // Revision 2 reads Chinese and English as well and starts in about 2 s.
        request.revision = VNRecognizeTextRequestRevision2
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { o in
            guard let t = o.topCandidates(1).first else { return nil }
            let b = o.boundingBox
            return TextBox(text: t.string, frame: CGRect(x: b.minX * 1000, y: (1 - b.maxY) * 1000,
                                                         width: b.width * 1000, height: b.height * 1000))
        }
    }
}
