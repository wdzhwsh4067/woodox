import CoreGraphics
import Foundation

/// A piece of text found on screen. `frame` is in the 0...1000 space the model uses, origin top left.
public struct TextBox: Equatable {
    public let text: String
    public let frame: CGRect
    public init(text: String, frame: CGRect) {
        self.text = text
        self.frame = frame
    }
    public var center: CGPoint { CGPoint(x: frame.midX, y: frame.midY) }
}

public enum Grounding: Equatable {
    case found(CGPoint, label: String)
    case ambiguous([TextBox])
    case notFound
}

/// Turns what the model asked for into an exact point. The model decides what to click;
/// on-device text recognition decides where it is.
public enum Grounder {
    public static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .widthInsensitive, .diacriticInsensitive], locale: nil)
            .filter { !$0.isWhitespace }
    }

    public static func locate(text: String?, hint: CGPoint?, in boxes: [TextBox]) -> Grounding {
        guard let text, !normalize(text).isEmpty else {
            guard let hint else { return .notFound }
            return .found(hint, label: nearbyLabel(hint, in: boxes))
        }
        let want = normalize(text)
        let exact = boxes.filter { normalize($0.text) == want }
        var matches = exact
        if exact.isEmpty {
            let inside = boxes.filter { normalize($0.text).contains(want) }
            // A short label is more likely a button than a sentence that happens to contain the words.
            let short = inside.filter { normalize($0.text).count <= want.count * 2 }
            matches = (short.isEmpty ? inside : short).map { narrow($0, to: want) }
        }
        if matches.isEmpty { return .notFound }
        if matches.count == 1 { return .found(matches[0].center, label: matches[0].text) }
        guard let hint else { return .ambiguous(matches) }
        let ranked = matches.sorted { distance($0.center, hint) < distance($1.center, hint) }
        // The hint has to separate the candidates clearly, otherwise ask again.
        if distance(ranked[0].center, hint) * 1.5 < distance(ranked[1].center, hint) {
            return .found(ranked[0].center, label: ranked[0].text)
        }
        return .ambiguous(ranked)
    }

    /// The part of a line that holds the wanted words, so the click lands on them and not on the middle of the line.
    static func narrow(_ box: TextBox, to want: String) -> TextBox {
        let line = normalize(box.text)
        guard let r = line.range(of: want) else { return box }
        func width(_ s: Substring) -> CGFloat { s.unicodeScalars.reduce(0) { $0 + ($1.value > 0x2E7F ? 2 : 1) } }
        let all = width(line[...])
        let from = width(line[..<r.lowerBound]) / all, to = width(line[..<r.upperBound]) / all
        return TextBox(text: box.text, frame: CGRect(x: box.frame.minX + box.frame.width * from, y: box.frame.minY,
                                                     width: box.frame.width * (to - from), height: box.frame.height))
    }

    /// Text at or right next to a point, so a click by coordinates is still risk-checked.
    static func nearbyLabel(_ p: CGPoint, in boxes: [TextBox]) -> String {
        boxes.filter { $0.frame.insetBy(dx: -15, dy: -15).contains(p) }.map(\.text).joined(separator: " ")
    }

    static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
}
