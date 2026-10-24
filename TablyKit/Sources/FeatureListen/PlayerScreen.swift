import AVKit
import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct PlayerScreen: View {
    @Environment(ListenPlayer.self) private var player

    public init() {}

    public var body: some View {
        NavigationStack {
            PlayerLines()
                .safeAreaBar(edge: .top, spacing: 0) { PlayerHeader() }
                .safeAreaBar(edge: .bottom, spacing: 0) { PlayerControls() }
                #if !os(visionOS)
                    .scrollEdgeEffectStyle(.soft, for: .all)
                #endif
                .background(.groupedBackground)
                .fontDesign(.rounded)
                #if os(macOS)
                    .frame(minWidth: .inspectorMax, minHeight: .readableColumn)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(player.closeTitle, systemImage: "chevron.down") {
                            player.isPresented = false
                        }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button(player.stopTitle, systemImage: "xmark") { player.stop() }
                    }
                }
        }
    }
}

private struct PlayerHeader: View {
    @Environment(ListenPlayer.self) private var player

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            Text(player.nowPlayingTitle).font(.titleMedium).lineLimit(2)
            Text(player.authorText).font(.rowDetail).foregroundStyle(.secondary)
        }
        .padding(.horizontal, .spaceInset)
        .frame(maxWidth: .readableColumn, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.bottom, .spaceS)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct PlayerLines: View {
    @Environment(ListenPlayer.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: .spaceL) {
                    ForEach(player.lines) { line in
                        PlayerLine(line: line)
                            .id(line.id)
                    }
                }
                .padding(.horizontal, .spaceInset)
                .padding(.vertical, .spaceXL)
                .frame(maxWidth: .readableColumn, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: player.index, initial: true) { _, index in
                withAnimation(reduceMotion ? nil : .smooth) {
                    proxy.scrollTo(index, anchor: .center)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(Text(player.currentLine?.text ?? ""))
    }
}

private struct PlayerLine: View {
    @Environment(ListenPlayer.self) private var player
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let line: SpeechLine

    private var isCurrent: Bool { line.id == player.index }

    var body: some View {
        Button {
            player.jump(to: line.id)
        } label: {
            Text(line.text)
                .font(line.kind == .title || line.kind == .heading ? .titleMedium : .title3)
                .fontWeight(isCurrent ? .bold : .semibold)
                .italic(line.kind == .notice)
                .foregroundStyle(isCurrent ? AnyShapeStyle(appTint) : AnyShapeStyle(.primary))
                .opacity(isCurrent ? 1 : player.wasRead(line) ? .opacitySoft : .opacityStrong)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : .smooth, value: isCurrent)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

private struct PlayerControls: View {
    var body: some View {
        VStack(spacing: .spaceXL) {
            PlayerProgress()
            PlayerTransport()
            PlayerOptions()
        }
        .padding(.horizontal, .spaceXL)
        .padding(.vertical, .spaceL)
        .surface(in: .rect(cornerRadius: .radiusGroup))
        .padding(.horizontal, .spaceS)
        .padding(.bottom, .spaceS)
        .frame(maxWidth: .readableColumn)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

private struct PlayerProgress: View {
    @Environment(ListenPlayer.self) private var player
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            ProgressView(value: player.progress).tint(appTint)
                .animation(reduceMotion ? nil : .smooth, value: player.progress)
            AdaptiveStack(spacing: .space2XS) {
                Text(player.progressText)
                    .contentTransition(.numericText(value: Double(player.index)))
                    .animation(reduceMotion ? nil : .snappy, value: player.index)
                Spacer(minLength: .spaceS)
                if let status = player.statusText {
                    Text(status).foregroundStyle(player.isFailed ? Color.negative : Color.secondary)
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }
}

private struct PlayerTransport: View {
    @Environment(ListenPlayer.self) private var player
    @Environment(\.appTint) private var appTint

    var body: some View {
        HStack {
            Button(player.previousTitle, systemImage: "backward.fill") { player.previous() }
                .font(.icon(.l))
                .frame(maxWidth: .infinity, minHeight: .playControl)
            Button(player.playTitle, systemImage: player.playSymbol) { player.toggle() }
                .font(.icon(.l, weight: .bold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: .playControl, height: .playControl)
                .prominentButton()
                .buttonBorderShape(.circle)
                .tint(appTint)
            Button(player.nextTitle, systemImage: "forward.fill") { player.next() }
                .font(.icon(.l))
                .frame(maxWidth: .infinity, minHeight: .playControl)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .tint(.primary)
    }
}

private struct PlayerOptions: View {
    @Environment(ListenPlayer.self) private var player
    @Environment(\.appTint) private var appTint
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section

    var body: some View {
        @Bindable var player = player
        HStack {
            Menu {
                Picker(player.speedTitle, selection: $player.rate) {
                    ForEach(ListenPlayer.rates, id: \.self) { rate in
                        Text(verbatim: player.rateTitle(rate)).tag(rate)
                    }
                }
            } label: {
                Text(verbatim: player.rateTitle(player.rate))
                    .font(.headline.weight(.bold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, minHeight: .rowHeight)
                    .contentShape(.rect)
            }
            .accessibilityLabel(player.speedTitle)
            .accessibilityValue(player.rateTitle(player.rate))
            if player.hasComments {
                Button {
                    player.readsComments.toggle()
                } label: {
                    Label(player.commentsTitle, systemImage: "bubble.left.and.bubble.right")
                        .labelStyle(.iconOnly)
                        .font(.icon(.m, weight: .semibold))
                        .foregroundStyle(player.readsComments ? appTint : Color.secondary)
                        .frame(maxWidth: .infinity, minHeight: .rowHeight)
                        .contentShape(.rect)
                }
                .accessibilityValue(player.commentsValue)
                .accessibilityAddTraits(player.readsComments ? .isSelected : [])
                .accessibilityIdentifier("listen.comments")
            }
            #if os(iOS)
                RoutePicker()
                    .frame(width: .rowHeight, height: .rowHeight)
                    .frame(maxWidth: .infinity)
            #endif
            Button {
                player.isPresented = false
                open(.voices, in: section)
            } label: {
                Label(player.voicesTitle, systemImage: "waveform")
                    .labelStyle(.iconOnly)
                    .font(.icon(.m, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: .rowHeight)
                    .contentShape(.rect)
            }
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.secondary)
        .tint(.secondary)
    }
}

#if os(iOS)
    private struct RoutePicker: UIViewRepresentable {
        func makeUIView(context: Context) -> AVRoutePickerView {
            let view = AVRoutePickerView()
            view.prioritizesVideoDevices = false
            view.tintColor = .secondaryLabel
            return view
        }

        func updateUIView(_ view: AVRoutePickerView, context: Context) {}
    }
#endif
