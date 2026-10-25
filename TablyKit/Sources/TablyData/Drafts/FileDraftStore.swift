import CryptoKit
import Foundation
import TablyDomain

actor FileDraftStore: DraftStore {
    private let folder: URL

    init(folder: URL) {
        self.folder = folder
    }

    static func standard() -> FileDraftStore {
        let base =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return FileDraftStore(folder: base.appending(path: "Drafts", directoryHint: .isDirectory))
    }

    func draft(for key: String) -> LocalDraft? {
        guard let data = try? Data(contentsOf: url(for: key)) else { return nil }
        return try? JSONDecoder().decode(LocalDraft.self, from: data)
    }

    func localDrafts() -> [LocalDraft] {
        let files =
            (try? FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: nil)) ?? []
        return
            files
            .filter { $0.pathExtension == "json" && $0 != sentURL }
            .compactMap { url in
                (try? Data(contentsOf: url)).flatMap {
                    try? JSONDecoder().decode(LocalDraft.self, from: $0)
                }
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func save(_ draft: LocalDraft, for key: String) {
        guard !draft.isEmpty else {
            remove(key)
            return
        }
        guard let data = try? JSONEncoder().encode(draft) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: url(for: key), options: [.atomic, .completeFileProtection])
    }

    func remove(_ key: String) {
        try? FileManager.default.removeItem(at: url(for: key))
    }

    func sentDrafts() -> [SentDraft] {
        guard let data = try? Data(contentsOf: sentURL),
            let list = try? JSONDecoder().decode([SentDraft].self, from: data)
        else { return [] }
        return list.sorted { $0.savedAt > $1.savedAt }
    }

    func saveSent(_ draft: SentDraft) {
        var list = sentDrafts()
        list.removeAll { $0.reference == draft.reference }
        list.append(draft)
        write(list)
    }

    func removeSent(_ reference: PublicationReference) {
        write(sentDrafts().filter { $0.reference != reference })
    }

    private var sentURL: URL { folder.appending(path: "sent.json") }

    private func write(_ list: [SentDraft]) {
        guard let data = try? JSONEncoder().encode(list) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: sentURL, options: [.atomic, .completeFileProtection])
    }

    private func url(for key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
        return folder.appending(path: "\(digest).json")
    }
}
