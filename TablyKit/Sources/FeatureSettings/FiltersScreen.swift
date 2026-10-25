import FeatureCore
import Foundation
import Observation
import SwiftUI
import TablyDesignSystem
import TablyDomain

@MainActor @Observable
final class FiltersModel {
    let library: LibraryState
    var draft = ""

    init(library: LibraryState) {
        self.library = library
    }

    var terms: [MutedTerm] { library.mutedTerms }
    var canAdd: Bool { TextFilter.key(draft).count >= LibraryState.minimumMutedLength }

    func add() async {
        guard canAdd else { return }
        if await library.mute(draft) { draft = "" }
    }

    func remove(_ term: MutedTerm) async {
        await library.unmute(term)
    }

    func isOn(_ place: FilterPlace) -> Bool { library.filterPlaces.contains(place) }

    func set(_ place: FilterPlace, isOn: Bool) {
        library.setFilter(place, isOn: isOn)
    }

    static func title(of place: FilterPlace) -> String {
        switch place {
        case .feed: String(appLocalized: "Feed")
        case .home: String(appLocalized: "Home")
        case .trending: String(appLocalized: "Trending")
        case .sources: String(appLocalized: "Sources")
        }
    }

    var summary: String? {
        terms.isEmpty ? nil : terms.count.formatted(.number.locale(.app))
    }
}

struct FiltersRow: View {
    @Environment(LibraryState.self) private var library: LibraryState?
    @Environment(\.pro) private var pro

    var body: some View {
        if let library {
            SettingsRow(
                "Filters", symbol: "line.3.horizontal.decrease", color: RetroColor.indigo.color,
                value: pro.lockedValue
                    ?? (library.mutedTerms.isEmpty
                        ? nil : library.mutedTerms.count.formatted(.number.locale(.app)))
            ) {
                FiltersScreen(model: FiltersModel(library: library))
            }
        }
    }
}

struct FiltersScreen: View {
    @State private var model: FiltersModel
    @Environment(\.pro) private var pro

    init(model: FiltersModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        SettingsPage("Filters") {
            ProShowcaseSection(.filters)
            Section {
                #if !os(tvOS)
                    HStack(spacing: .spaceM) {
                        TextField("Word or topic", text: $model.draft)
                            .autocorrectionDisabled()
                            .onSubmit(add)
                        Button("Mute", action: add)
                            .buttonStyle(.borderless)
                            .disabled(!model.canAdd)
                            .accessibilityValue(pro.requirement)
                    }
                #endif
                ForEach(model.terms) { term in
                    HStack {
                        Text(verbatim: term.term).frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            Task { await model.remove(term) }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                                .contentShape(.rect)
                        }
                        .foregroundStyle(.secondary)
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Text("Unmute \(term.term)"))
                    }
                }
            } header: {
                Text("Muted")
            } footer: {
                Text(
                    "Posts and articles whose title has a muted word leave these places. Whole words only, ignoring accents."
                )
            }
            Section {
                ForEach(FilterPlace.allCases) { place in
                    Toggle(
                        FiltersModel.title(of: place),
                        isOn: Binding(
                            get: { model.isOn(place) }, set: { model.set(place, isOn: $0) }))
                }
            } header: {
                Text("Where")
            }
        }
    }

    private func add() {
        pro.perform { Task { await model.add() } }
    }
}
