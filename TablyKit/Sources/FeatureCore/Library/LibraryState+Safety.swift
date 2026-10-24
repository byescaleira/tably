import Foundation
import TablyDomain

extension LibraryState {
    public var isConfirmingBlock: Bool {
        get { pendingBlock != nil }
        set { if !newValue { pendingBlock = nil } }
    }

    public func isVisible(_ reference: PublicationReference) -> Bool {
        !hiddenKeys.contains(reference.key) && !isBlocked(reference.username)
    }

    public func visible(_ publications: [Publication]) -> [Publication] {
        publications.filter { isVisible($0.reference) }
    }

    public func isHidden(_ reference: PublicationReference) -> Bool {
        hiddenKeys.contains(reference.key)
    }

    public func isBlocked(_ username: String) -> Bool {
        blockedUsernames.contains(username.lowercased())
    }

    public func hide(_ publication: Publication) async {
        hiddenKeys.insert(publication.reference.key)
        await safety.saveHidden(HiddenRecord(publication: publication, hiddenAt: currentDate))
        revision += 1
    }

    public func showAgain(_ reference: PublicationReference) async {
        hiddenKeys.remove(reference.key)
        await safety.removeHidden(reference)
        revision += 1
    }

    public func askToBlock(_ username: String) {
        pendingBlock = username
    }

    public func blockConfirmed() async {
        guard let username = pendingBlock else { return }
        pendingBlock = nil
        blockedUsernames.insert(username.lowercased())
        await safety.saveBlock(BlockRecord(username: username, blockedAt: currentDate))
        revision += 1
    }

    public func unblock(_ username: String) async {
        blockedUsernames.remove(username.lowercased())
        await safety.removeBlock(username)
        revision += 1
    }

    public var blockGuideTitle: String {
        String(appLocalized: "Block @\(pendingBlock ?? "")?")
    }

    public var blockGuideMessage: String {
        String(
            appLocalized:
                "Their posts leave your lists and their comments are hidden in Tably. TabNews isn't notified, and you can unblock in Settings."
        )
    }

    public func hiddenRecords() async -> [HiddenRecord] { await safety.hidden() }

    public func blockRecords() async -> [BlockRecord] { await safety.blocks() }

    func loadSafety() async {
        await loadFilters()
        hiddenKeys.formUnion(await safety.hidden().map(\.reference.key))
        blockedUsernames.formUnion(await safety.blocks().map { $0.username.lowercased() })
    }
}
