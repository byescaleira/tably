import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct SettingsScreen<Top: View, Bottom: View>: View {
    private let title: LocalizedStringKey
    private let top: Top
    private let bottom: Bottom

    public init(
        title: LocalizedStringKey, @ViewBuilder top: () -> Top, @ViewBuilder bottom: () -> Bottom
    ) {
        self.title = title
        self.top = top()
        self.bottom = bottom()
    }

    public var body: some View {
        Group {
            #if os(macOS)
                Form { SettingsSections(top: top, bottom: bottom) }.formStyle(.grouped)
            #else
                AdaptiveList { SettingsSections(top: top, bottom: bottom) }
            #endif
        }
        .fontDesign(.rounded)
        .navigationTitle(title)
    }
}

extension SettingsScreen where Top == EmptyView, Bottom == EmptyView {
    public init() {
        self.init(title: "Settings") {
            EmptyView()
        } bottom: {
            EmptyView()
        }
    }
}

private struct SettingsSections<Top: View, Bottom: View>: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.showGuide) private var showGuide
    @Environment(\.featureFlags) private var flags
    let top: Top
    let bottom: Bottom

    var body: some View {
        top
        Section {
            SettingsRow(
                "Appearance", symbol: "paintbrush", color: RetroColor.tangerine.color,
                value: settings.appearance.title
            ) {
                AppearanceScreen()
            }
            SettingsRow(
                "Language", symbol: "globe", color: RetroColor.teal.color,
                value: settings.language.nativeName
            ) {
                SettingsPage("Language") { LanguageSection() }
            }
        } header: {
            Text("General")
        }
        ContentSafetySection()
        Section {
            if showGuide != nil, flags?.isOn(.guides) != false {
                SettingsRow("Guides", symbol: "book", color: RetroColor.avocado.color) {
                    GuidesHubScreen()
                }
            }
            SettingsRow(
                "About Tably", symbol: "info.circle", color: RetroColor.indigo.color,
                value: settings.info.version
            ) {
                AboutScreen()
            }
        } header: {
            Text("Help")
        } footer: {
            Text("Tably is an independent app and isn't affiliated with TabNews.")
        }
        if flags?.isOn(.pro) == true {
            ProPreviewSection()
            VoicesSection()
        }
        bottom
        DevelopmentRow()
    }
}

private struct DevelopmentRow: View {
    @Environment(\.featureFlags) private var flags

    var body: some View {
        #if DEBUG
            if flags != nil {
                Section {
                    SettingsRow("Developer", symbol: "hammer", color: RetroColor.coffee.color) {
                        SettingsPage("Developer") {
                            FlagsSection()
                            WelcomeDebugSection()
                            MarkdownPreviewRow()
                        }
                    }
                }
            }
        #endif
    }
}

private struct VoicesSection: View {
    @Environment(\.featureFlags) private var flags
    @Environment(\.opensRoutes) private var opensRoutes
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section

    var body: some View {
        #if !os(tvOS)
            if opensRoutes, flags?.isOn(.voices) == true {
                Section {
                    SettingsRouteRow("Voices", symbol: "waveform", color: RetroColor.teal.color) {
                        open(.voices, in: section)
                    }
                } footer: {
                    Text("Download a voice to hear posts and comments read out loud.")
                }
            }
        #endif
    }
}

private struct ProPreviewSection: View {
    @Environment(SettingsModel.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section {
            Button {
                settings.confirmTasteReset()
            } label: {
                IconRow(
                    "Reset Taste Profile", symbol: "arrow.counterclockwise",
                    color: RetroColor.plum.color)
            }
            .buttonStyle(.plain)
        } header: {
            Text("Tably Pro Preview")
        } footer: {
            Text("For You learns from what you like, read and rate on this device.")
        }
        .sheet(isPresented: $settings.isConfirmingTasteReset) { TasteResetGuide() }
    }
}

private struct TasteResetGuide: View {
    @Environment(SettingsModel.self) private var settings

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Reset") { settings.resetTaste() },
            secondary: GuideAction("Cancel") { settings.isConfirmingTasteReset = false }
        ) {
            GuidePage(verbatim: settings.tasteResetTitle, message: settings.tasteResetMessage) {
                TablyAnimationView(.posts)
            }
        }
    }
}
