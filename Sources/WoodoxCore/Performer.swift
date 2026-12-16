import AppKit

/// How one step ended.
public enum Outcome: Equatable {
    case done(label: String)
    case practice(label: String)
    case declined
    case notFound
    case ambiguous([TextBox])
    case changed
    case stopped
    case failed(String)

    public var forModel: String {
        switch self {
        case .done(let l): return "done" + (l.isEmpty ? "" : ", clicked “\(l)”")
        case .practice(let l): return "dry run: would have done it" + (l.isEmpty ? "" : " on “\(l)”") + ". Nothing changed; tell the user."
        case .declined: return "the user declined"
        case .notFound: return "that text is not on screen; look again or use x and y"
        case .ambiguous(let boxes):
            let list = boxes.prefix(6).map { "“\($0.text)” at \(Int($0.center.x)),\(Int($0.center.y))" }.joined(separator: "; ")
            return "several matches, add x and y: \(list)"
        case .changed: return "the screen changed; look again"
        case .stopped: return "stopped: the user spoke"
        case .failed(let m): return "failed: \(m)"
        }
    }

    /// Added after the step's own name, so a finished step needs no words.
    public var forUser: String {
        switch self {
        case .done: return ""
        case .practice: return L(" (practice, not done)", "（演练，没有真的执行）")
        case .declined: return L(": not allowed", "：你没有允许")
        case .notFound: return L(": not found on screen", "：屏幕上没找到")
        case .ambiguous(let b): return L(": \(b.count) matches", "：找到 \(b.count) 个")
        case .changed: return L(": the screen changed, try again", "：画面变了，再说一次")
        case .stopped: return L(": stopped", "：已停止")
        case .failed(let m): return L(": ", "：") + m
        }
    }
}

/// Carries out one step: finds the place, asks when it is risky, then acts. Every mode goes through here.
public struct Performer {
    public let act: Bool
    let capture: () async throws -> Shot
    let approve: (String) async -> Bool

    public init(act: Bool, capture: @escaping () async throws -> Shot = Screen.capture,
                approve: @escaping (String) async -> Bool) {
        self.act = act
        self.capture = capture
        self.approve = approve
    }

    public func perform(_ call: ToolCall) async -> Outcome {
        if Task.isCancelled { return .stopped }
        do { return try await attempt(call) } catch is CancellationError { return .stopped } catch { return .failed("\(error)") }
    }

    private func attempt(_ call: ToolCall) async throws -> Outcome {
        let action = try Action.parse(name: call.name, args: call.args)
        var place: Place?
        if case .click(_, let text, let hint, _) = action {
            switch try await locate(text, hint) {
            case .success(let p): place = p
            case .failure(let miss): return miss.outcome
            }
        }
        let label = place?.label ?? ""
        guard act else { return .practice(label: label) }
        if action.needsConfirmation(label: label) {
            var what = call.summary
            // Show what is really under the pointer, not only what the model claims.
            if !label.isEmpty { what += "\n" + L("On screen: ", "屏幕上的文字：") + label }
            if case .press(let keys) = action, keys.last == "return" || keys.last == "enter" {
                what += "\n" + L("This may send or submit.", "这一步可能会发送或提交。")
            }
            guard await approve(what) else { return .declined }
            // The screen may have changed while the question was open.
            if case .click(_, let text, let hint, _) = action {
                guard case .success(let again) = try await locate(text, hint), again.label == label else { return .changed }
                place = again
            }
        }
        try Task.checkCancellation()
        switch action {
        case .click(_, _, _, let double): try await Hands.click(place!.point, double: double)
        case .type(let text): try await Hands.type(text)
        case .press(let keys): Hands.press(keys)
        case .scroll(let n): Hands.scroll(n)
        case .openApp(let name): try await Hands.open(name)
        }
        return .done(label: label)
    }

    private struct Place { let point: CGPoint, label: String }
    private struct Miss: Error { let outcome: Outcome }

    private func locate(_ text: String?, _ hint: CGPoint?) async throws -> Result<Place, Miss> {
        let shot = try await capture()
        switch Grounder.locate(text: text, hint: hint, in: try Screen.read(shot.image)) {
        case .found(let p, let label): return .success(Place(point: shot.point(p), label: label))
        case .notFound: return .failure(Miss(outcome: .notFound))
        case .ambiguous(let boxes): return .failure(Miss(outcome: .ambiguous(boxes)))
        }
    }
}
