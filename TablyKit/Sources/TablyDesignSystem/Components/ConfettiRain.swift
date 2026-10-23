import SwiftUI

public struct ConfettiRain: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burst: ConfettiBurst?
    private let trigger: Int
    private let colors: [Color]

    public static let palette: [Color] = [
        .retroMustard, .retroOrange, .retroRust, .retroOlive, .retroTeal, .retroDenim, .retroPlum,
    ]

    public init(trigger: Int, colors: [Color] = ConfettiRain.palette) {
        self.trigger = trigger
        self.colors = colors
    }

    public var body: some View {
        TimelineView(.animation(paused: burst == nil)) { timeline in
            Canvas { context, size in
                burst?.draw(in: context, size: size, at: timeline.date)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) {
            guard !reduceMotion else { return }
            burst = ConfettiBurst(colors: colors, start: .now)
        }
        .task(id: burst?.start) {
            guard burst != nil else { return }
            try? await Task.sleep(for: .seconds(ConfettiBurst.duration))
            burst = nil
        }
    }
}

private struct ConfettiBurst {
    static let duration = 1.6
    static let fade = 0.3
    static let count = 90

    let start: Date
    let pieces: [ConfettiPiece]

    init(colors: [Color], start: Date) {
        self.start = start
        pieces = (0..<Self.count).map { _ in
            ConfettiPiece(color: colors.randomElement() ?? .accentColor)
        }
    }

    func draw(in context: GraphicsContext, size: CGSize, at date: Date) {
        let elapsed = date.timeIntervalSince(start)
        let opacity = min(1, max(0, (Self.duration - elapsed) / Self.fade))
        for piece in pieces {
            piece.draw(in: context, size: size, elapsed: elapsed, opacity: opacity)
        }
    }
}

private struct ConfettiPiece {
    let color: Color
    let column = Double.random(in: 0...1)
    let delay = Double.random(in: 0...0.35)
    let speed = Double.random(in: 0.5...0.8)
    let gravity = Double.random(in: 0.35...0.55)
    let sway = Double.random(in: 6...20)
    let swayRate = Double.random(in: 4...9)
    let phase = Double.random(in: 0...(2 * .pi))
    let spin = Double.random(in: -9...9)
    let flipRate = Double.random(in: 6...14)
    let width = Double.random(in: 5...8)
    let height = Double.random(in: 9...14)

    func draw(in context: GraphicsContext, size: CGSize, elapsed: Double, opacity: Double) {
        let time = elapsed - delay
        guard time > 0 else { return }
        let drop = (speed * time + gravity * time * time) * size.height - height
        guard drop < size.height + height else { return }
        var piece = context
        piece.opacity = opacity
        piece.translateBy(x: column * size.width + sin(time * swayRate + phase) * sway, y: drop)
        piece.rotate(by: .radians(time * spin + phase))
        piece.scaleBy(x: cos(time * flipRate + phase), y: 1)
        piece.fill(
            Path(
                roundedRect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height),
                cornerRadius: .spaceHairline),
            with: .color(color))
    }
}
