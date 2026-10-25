import SwiftUI

extension View {
    public func confettiSource(_ id: some Hashable) -> some View {
        anchorPreference(key: ConfettiSources.self, value: .bounds) { [AnyHashable(id): $0] }
    }

    public func confetti(trigger: Int, from id: (some Hashable)?) -> some View {
        overlayPreferenceValue(ConfettiSources.self) { sources in
            GeometryReader { proxy in
                ConfettiBurstView(
                    trigger: trigger,
                    origin: id.flatMap { sources[AnyHashable($0)] }.map { proxy[$0] })
            }
        }
    }
}

public enum ConfettiPalette {
    public static let colors: [Color] = [
        .retroMustard, .retroOrange, .retroRust, .retroOlive, .retroTeal, .retroDenim, .retroPlum,
    ]
}

private struct ConfettiSources: PreferenceKey {
    static var defaultValue: [AnyHashable: Anchor<CGRect>] { [:] }

    static func reduce(
        value: inout [AnyHashable: Anchor<CGRect>], nextValue: () -> [AnyHashable: Anchor<CGRect>]
    ) {
        value.merge(nextValue()) { $1 }
    }
}

private struct ConfettiBurstView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burst: ConfettiBurst?
    let trigger: Int
    let origin: CGRect?

    var body: some View {
        TimelineView(.animation(paused: burst == nil)) { timeline in
            Canvas { context, _ in
                burst?.draw(in: context, at: timeline.date)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) {
            guard !reduceMotion, let origin else { return }
            burst = ConfettiBurst(origin: origin, start: .now)
        }
        .task(id: burst?.start) {
            guard burst != nil else { return }
            try? await Task.sleep(for: .seconds(ConfettiBurst.duration))
            burst = nil
        }
    }
}

private struct ConfettiBurst {
    static let duration = 1.8
    static let fade = 0.5
    static let count = 90

    let start: Date
    let pieces: [ConfettiPiece]

    init(origin: CGRect, start: Date) {
        self.start = start
        pieces = (0..<Self.count).map { _ in ConfettiPiece(origin: origin) }
    }

    func draw(in context: GraphicsContext, at date: Date) {
        let elapsed = date.timeIntervalSince(start)
        let opacity = min(1, max(0, (Self.duration - elapsed) / Self.fade))
        for piece in pieces {
            piece.draw(in: context, elapsed: elapsed, opacity: opacity)
        }
    }
}

private struct ConfettiPiece {
    static let gravity = 1_300.0
    static let drag = 2.6
    static let pop = 0.12

    let start: CGPoint
    let velocity: CGVector
    let color = ConfettiPalette.colors.randomElement() ?? .accentColor
    let isRound = Double.random(in: 0...1) < 0.3
    let spin = Double.random(in: -12...12)
    let flipRate = Double.random(in: 8...16)
    let phase = Double.random(in: 0...(2 * .pi))
    let width = Double.random(in: 5...8)
    let height = Double.random(in: 8...13)

    init(origin: CGRect) {
        start = CGPoint(
            x: origin.midX + .random(in: -origin.width / 4...origin.width / 4),
            y: origin.midY + .random(in: -origin.height / 4...origin.height / 4))
        let angle = -Double.pi / 2 + .random(in: -1.4...1.4)
        let isNear = Double.random(in: 0...1) < 0.25
        let speed = isNear ? Double.random(in: 180...420) : Double.random(in: 480...1_050)
        velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }

    func draw(in context: GraphicsContext, elapsed time: Double, opacity: Double) {
        let slowdown = (1 - exp(-Self.drag * time)) / Self.drag
        let fall = Self.gravity / Self.drag
        let left = start.x + velocity.dx * slowdown + sin(time * flipRate / 2 + phase) * time * 8
        let top = start.y + (velocity.dy - fall) * slowdown + fall * time
        var piece = context
        piece.opacity = opacity
        piece.translateBy(x: left, y: top)
        let grow = 0.3 + 0.7 * min(1, time / Self.pop)
        piece.scaleBy(x: grow, y: grow)
        piece.rotate(by: .radians(time * spin + phase))
        piece.scaleBy(x: cos(time * flipRate + phase), y: 1)
        let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        let shape =
            isRound
            ? Path(ellipseIn: CGRect(x: -width / 2, y: -width / 2, width: width, height: width))
            : Path(roundedRect: rect, cornerRadius: .spaceHairline)
        piece.fill(shape, with: .color(color))
    }
}
