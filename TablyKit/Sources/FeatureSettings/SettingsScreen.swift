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
                            MarkdownPreviewRow()
                        }
                    }
                }
            }
        #endif
    }
}
