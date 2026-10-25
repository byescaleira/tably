#if !os(tvOS)
    import FeatureCore
    import SwiftUI
    import TablyDesignSystem
    import TablyDomain
    import UniformTypeIdentifiers

    public struct AddSourceScreen: View {
        @Environment(AddSourceModel.self) private var model
        @Environment(\.dismiss) private var dismiss
        @State private var isImporting = false

        public init() {}

        public var body: some View {
            @Bindable var model = model
            NavigationStack {
                Form {
                    if !model.canAddMore { ProShowcaseSection(.sources) }
                    AddressSection()
                    SuggestionsSection()
                    ImportSection(isImporting: $isImporting)
                }
                .formStyle(.grouped)
                .readableWidth()
                .fontDesign(.rounded)
                .navigationTitle(model.title)
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(model.doneTitle) { dismiss() }
                    }
                }
                .errorAlert($model.error)
                .fileImporter(
                    isPresented: $isImporting, allowedContentTypes: [.xml, .data]
                ) { result in
                    guard case .success(let url) = result else { return }
                    model.importFile(url)
                }
                .onChange(of: model.announcement) { _, text in
                    guard let text else { return }
                    AccessibilityNotification.Announcement(text).post()
                }
                .onDisappear { model.cancel() }
            }
            .presentationSizing(.form)
        }
    }

    private struct AddressSection: View {
        @Environment(AddSourceModel.self) private var model
        @FocusState private var isFocused: Bool

        var body: some View {
            @Bindable var model = model
            Section {
                TextField(model.fieldTitle, text: $model.address)
                    .textContentType(.URL)
                    .autocorrectionDisabled()
                    .focused($isFocused)
                    .onSubmit { Task { await model.submit() } }
                    #if os(iOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                    #endif
                    .disabled(!model.canAddMore)
                Button {
                    Task { await model.submit() }
                } label: {
                    ZStack {
                        Text(model.submitTitle).opacity(model.isWorking ? 0 : 1)
                        if model.isWorking { ProgressView() }
                    }
                    .frame(maxWidth: .infinity, minHeight: .rowHeight)
                }
                .disabled(!model.canSubmit)
            } footer: {
                Text(model.fieldFooter)
            }
        }
    }

    private struct SuggestionsSection: View {
        @Environment(AddSourceModel.self) private var model

        var body: some View {
            Section {
                ForEach(model.suggestions) { suggestion in
                    SuggestionRow(suggestion: suggestion)
                }
            } header: {
                Text(model.suggestionsTitle)
            }
        }
    }

    private struct SuggestionRow: View {
        @Environment(AddSourceModel.self) private var model
        let suggestion: SourceSuggestion

        var body: some View {
            AdaptiveRow(spacing: .spaceM) {
                VStack(alignment: .leading, spacing: .spaceHairline) {
                    Text(verbatim: suggestion.title).font(.rowTitle)
                    Text(verbatim: model.languageTitle(suggestion))
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                SuggestionAction(suggestion: suggestion)
            }
        }
    }

    private struct SuggestionAction: View {
        @Environment(AddSourceModel.self) private var model
        let suggestion: SourceSuggestion

        var body: some View {
            if model.isAdded(suggestion) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.amountRow)
                    .foregroundStyle(Color.retroOlive)
                    .accessibilityLabel(model.addedTitle(suggestion))
            } else if model.isAdding(suggestion) {
                ProgressView()
                    .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                    .accessibilityLabel(model.addingTitle(suggestion))
            } else {
                Button(model.submitTitle) { Task { await model.add(suggestion) } }
                    .accessibilityLabel(model.addTitle(suggestion))
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .tint(Color.primary)
                    .disabled(!model.canAdd(suggestion))
            }
        }
    }

    private struct ImportSection: View {
        @Environment(AddSourceModel.self) private var model
        @Binding var isImporting: Bool

        var body: some View {
            Section {
                Button(model.importTitle, systemImage: "square.and.arrow.down") {
                    isImporting = true
                }
                .disabled(!model.canAddMore || model.isWorking)
            } footer: {
                Text(model.importFooter)
            }
        }
    }
#endif
