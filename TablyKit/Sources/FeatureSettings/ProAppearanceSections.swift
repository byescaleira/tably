import FeatureCore
import SwiftUI
import TablyDesignSystem

struct AppIconSection: View {
    @Environment(SettingsModel.self) private var settings

    var body: some View {
        if AppIconSwitcher.isSupported {
            Section {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: .iconChoice), spacing: .spaceM)],
                    spacing: .spaceM
                ) {
                    ForEach(AppIcon.allCases) { IconChoice(icon: $0) }
                }
                .padding(.vertical, .spaceS)
                .sensoryFeedback(.selection, trigger: settings.appIcon)
            } header: {
                Text("App Icon").sectionTitle()
            }
        }
    }
}

private struct IconChoice: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.pro) private var pro
    @Environment(\.appTint) private var appTint
    let icon: AppIcon

    var body: some View {
        let isSelected = settings.appIcon == icon
        Button {
            choose()
        } label: {
            VStack(spacing: .spaceXS) {
                AppIconImage(icon: icon, size: .iconChoice)
                    .overlay(alignment: .topTrailing) { ProMark(isShown: icon.isPro) }
                    .padding(.space2XS)
                    .overlay {
                        RoundedRectangle(cornerRadius: .radiusM + .space2XS, style: .continuous)
                            .stroke(isSelected ? appTint : .clear, lineWidth: .spaceHairline * 1.5)
                    }
                Text(icon.title).font(.caption).lineLimit(1).minimumScaleFactor(0.8)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(icon.title)
        .accessibilityValue(icon.isPro ? pro.requirement : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func choose() {
        if icon.isPro {
            pro.perform { Task { await settings.setIcon(icon) } }
        } else {
            Task { await settings.setIcon(icon) }
        }
    }
}

struct ProColorSection: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.pro) private var pro

    var body: some View {
        Section {
            HStack(spacing: .spaceM) {
                ForEach(ProColor.allCases) { ProColorChoice(color: $0) }
            }
            .padding(.vertical, .spaceS)
        } header: {
            HStack(spacing: .spaceS) {
                Text("Pro Colors").sectionTitle()
                if let locked = pro.lockedValue { Chip(locked, color: .retroMustard) }
            }
        }
    }
}

private struct ProColorChoice: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.pro) private var pro
    let color: ProColor

    var body: some View {
        let isSelected = ProColor(hex: settings.tint) == color && pro.isPro
        Button {
            pro.perform { settings.tint = color.hex }
        } label: {
            Circle()
                .fill(color.color)
                .frame(width: .badgeM, height: .badgeM)
                .overlay { Circle().strokeBorder(Color.secondary.opacity(.opacitySoft)) }
                .overlay(alignment: .topTrailing) { ProMark(isShown: true) }
                .overlay {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(color.name)
        .accessibilityValue(pro.requirement)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ReadingThemeSection: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Section {
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: .spaceM, alignment: .top),
                    count: dynamicTypeSize.isAccessibilitySize ? 2 : 4),
                spacing: .spaceM
            ) {
                ForEach(ReadingTheme.allCases) { ReadingThemeChoice(theme: $0) }
            }
            .padding(.vertical, .spaceS)
            .sensoryFeedback(.selection, trigger: settings.readingTheme)
        } header: {
            Text("Reading Theme").sectionTitle()
        } footer: {
            Text("The reading theme colors posts and articles while you read.")
        }
    }
}

private struct ReadingThemeChoice: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.pro) private var pro
    @Environment(\.appTint) private var appTint
    let theme: ReadingTheme

    var body: some View {
        let isSelected = settings.effectiveReadingTheme == theme
        Button {
            if theme.isPro {
                pro.perform { settings.readingTheme = theme }
            } else {
                settings.readingTheme = theme
            }
        } label: {
            VStack(spacing: .spaceXS) {
                RoundedRectangle(cornerRadius: .radiusS, style: .continuous)
                    .fill(
                        theme.background.map(AnyShapeStyle.init)
                            ?? AnyShapeStyle(.groupedBackground)
                    )
                    .frame(height: .rowHeight)
                    .overlay {
                        Text(verbatim: "Aa")
                            .font(.rowTitle)
                            .foregroundStyle(
                                theme.text.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    }
                    .overlay(alignment: .topTrailing) { ProMark(isShown: theme.isPro) }
                    .overlay {
                        RoundedRectangle(cornerRadius: .radiusS, style: .continuous)
                            .stroke(
                                isSelected ? appTint : Color.secondary.opacity(.opacitySoft),
                                lineWidth: isSelected ? .spaceHairline * 1.5 : 1)
                    }
                Text(theme.title).font(.caption).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.title)
        .accessibilityValue(theme.isPro ? pro.requirement : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct ProMark: View {
    @Environment(\.pro) private var pro
    let isShown: Bool

    var body: some View {
        if isShown, !pro.isPro {
            Image(systemName: "crown.fill")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .padding(.space2XS)
                .background(Color.retroMustard, in: .circle)
                .offset(x: .space2XS, y: -.space2XS)
                .accessibilityHidden(true)
        }
    }
}
