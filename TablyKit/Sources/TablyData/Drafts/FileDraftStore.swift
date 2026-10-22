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

    private func url(for key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
        return folder.appending(path: "\(digest).json")
    }
}
