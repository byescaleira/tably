import Foundation
import TablyDomain

actor FileOfflineStore: OfflineStore {
    private let root: URL
    private let fileManager = FileManager.default

    init(root: URL) {
        self.root = root
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var excluded = root
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? excluded.setResourceValues(values)
        for leftover
            in (try? FileManager.default.contentsOfDirectory(
                at: root, includingPropertiesForKeys: nil)) ?? []
        where leftover.lastPathComponent.hasPrefix(".staging-") {
            try? FileManager.default.removeItem(at: leftover)
        }
    }

    static func standard() -> FileOfflineStore {
        let support =
            (try? FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil,
                create: true)) ?? FileManager.default.temporaryDirectory
        return FileOfflineStore(root: support.appending(path: "Saved", directoryHint: .isDirectory))
    }

    func post(_ reference: PublicationReference) async -> OfflinePost? {
        let file = folder(reference.key).appending(path: "post.json")
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(OfflinePost.self, from: data)
    }

    func write(_ post: OfflinePost, images: [String: Data]) async throws {
        let folder = folder(post.publication.reference.key)
        let staging = root.appending(
            path: ".staging-\(UUID().uuidString)", directoryHint: .isDirectory)
        try fileManager.createDirectory(
            at: staging.appending(path: "images"), withIntermediateDirectories: true)
        do {
            for (name, data) in images {
                try data.write(
                    to: staging.appending(path: "images").appending(path: name),
                    options: .completeFileProtectionUntilFirstUserAuthentication)
            }
            try JSONEncoder().encode(post).write(to: staging.appending(path: "post.json"))
            if fileManager.fileExists(atPath: folder.path(percentEncoded: false)) {
                try fileManager.removeItem(at: folder)
            }
            try fileManager.moveItem(at: staging, to: folder)
        } catch {
            try? fileManager.removeItem(at: staging)
            throw error
        }
    }

    func remove(_ reference: PublicationReference) async {
        try? fileManager.removeItem(at: folder(reference.key))
    }

    func removeAll() async {
        try? fileManager.removeItem(at: root)
    }

    func downloaded() async -> Set<String> {
        var keys: Set<String> = []
        for folder in folders() {
            guard let data = try? Data(contentsOf: folder.appending(path: "post.json")),
                let post = try? JSONDecoder().decode(OfflinePost.self, from: data)
            else { continue }
            keys.insert(post.publication.reference.key)
        }
        return keys
    }

    func size() async -> Int64 {
        guard
            let files = fileManager.enumerator(
                at: root, includingPropertiesForKeys: [.fileSizeKey])
        else { return 0 }
        var total: Int64 = 0
        for case let file as URL in files.allObjects {
            total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }

    func imageFiles() async -> [String: URL] {
        var files: [String: URL] = [:]
        for folder in folders() {
            let images = folder.appending(path: "images")
            for file
                in (try? fileManager.contentsOfDirectory(
                    at: images, includingPropertiesForKeys: nil)) ?? []
            {
                files[file.lastPathComponent] = file
            }
        }
        return files
    }

    private func folder(_ key: String) -> URL {
        root.appending(path: SavedImages.name(of: key), directoryHint: .isDirectory)
    }

    private func folders() -> [URL] {
        ((try? fileManager.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [])
            .filter { !$0.lastPathComponent.hasPrefix(".") }
    }
}
