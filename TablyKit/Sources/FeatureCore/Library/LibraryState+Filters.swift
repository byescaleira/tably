import Foundation
import TablyDomain

extension LibraryState {
    public static let minimumMutedLength = 2

    var mutedKeys: Set<String> { Set(mutedTerms.map(\.key)) }

    public func filters(_ place: FilterPlace) -> Bool {
        filtersEnabled && filterPlaces.contains(place) && !mutedTerms.isEmpty
    }

    public func isMuted(_ text: String, in place: FilterPlace) -> Bool {
        filters(place) && TextFilter.matches(text, keys: mutedKeys)
    }

    public func visible(_ publications: [Publication], in place: FilterPlace) -> [Publication] {
        visible(publications).filter { !isMuted($0.title ?? "", in: place) }
    }

    public func mutedCount(_ publications: [Publication], in place: FilterPlace) -> Int {
        guard filters(place) else { return 0 }
        return visible(publications).count { isMuted($0.title ?? "", in: place) }
    }

    @discardableResult
    public func mute(_ term: String) async -> Bool {
        let muted = MutedTerm(term: term, addedAt: currentDate)
        guard muted.key.count >= Self.minimumMutedLength, !mutedKeys.contains(muted.key) else {
            return false
        }
        mutedTerms.insert(muted, at: 0)
        await filters.saveMuted(muted)
        revision += 1
        return true
    }

    public func unmute(_ term: MutedTerm) async {
        mutedTerms.removeAll { $0.key == term.key }
        await filters.removeMuted(term.key)
        revision += 1
    }

    public func setFilter(_ place: FilterPlace, isOn: Bool) {
        if isOn { filterPlaces.insert(place) } else { filterPlaces.remove(place) }
        let off = FilterPlace.allCases.filter { !filterPlaces.contains($0) }.map(\.rawValue)
        defaults.set(off, forKey: Self.filterPlacesOffKey)
        revision += 1
    }

    func loadFilters() async {
        mutedTerms = await filters.muted()
    }
}
