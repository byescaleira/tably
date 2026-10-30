#if DEBUG
    import FeatureCore
    import SwiftUI
    import TablyDesignSystem

    struct DeveloperPage: View {
        @State private var model: DeveloperModel

        init(flags: FeatureFlags) {
            _model = State(initialValue: DeveloperModel(featureFlags: flags))
        }

        var body: some View {
            SettingsPage("Developer") {
                DeveloperFlagsSection(model.flags) {
                    Text(
                        "This device's rollout group: \(model.bucket). Only shown in development builds."
                    )
                }
                StoreDeveloperSection()
                WelcomeDebugSection()
                MarkdownPreviewRow()
                DeveloperLogSection(model.log)
                DeveloperDiagnosticsSection(model.diagnostics)
                DeletePreferencesSection(model: model)
            }
        }
    }

    private struct DeletePreferencesSection: View {
        @Bindable var model: DeveloperModel

        var body: some View {
            Section {
                Button {
                    model.isConfirmingDelete = true
                } label: {
                    IconRow(
                        "Delete Preferences", symbol: "trash", color: .negative,
                        titleColor: .negative)
                }
                .buttonStyle(.plain)
                .sheet(isPresented: $model.isConfirmingDelete) {
                    DeletePreferencesGuide(model: model)
                }
            } footer: {
                Text(verbatim: model.deleteFooter)
            }
        }
    }

    private struct DeletePreferencesGuide: View {
        let model: DeveloperModel

        var body: some View {
            GuideSheet(
                index: 0, count: 1,
                primary: GuideAction("Delete Preferences") { model.deletePreferences() },
                secondary: GuideAction("Cancel") { model.isConfirmingDelete = false }
            ) {
                GuidePage(
                    title: "Delete every Tably preference?",
                    message:
                        "Appearance, language, feed order, guides and tips go back to how they were on the first launch. Posts, drafts and the account stay."
                ) {
                    TablyAnimationView(.trouble)
                }
            }
        }
    }
#endif
