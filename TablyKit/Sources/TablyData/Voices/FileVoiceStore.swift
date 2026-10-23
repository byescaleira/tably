import CryptoKit
import Foundation
import Synchronization
import TablyDomain

actor FileVoiceStore: VoiceStore {
    static let catalogURL: URL = {
        guard let url = URL(string: "https://tably.byescaleira.com/voices/catalog.json") else {
            preconditionFailure("The voice catalog address is invalid.")
        }
        return url
    }()
    static let catalogLifetime: TimeInterval = 6 * 60 * 60

    private let folder: URL
    private let catalogURL: URL
    private let transport: any VoiceTransport
    private let now: @Sendable () -> Date

    init(
        folder: URL, catalogURL: URL = FileVoiceStore.catalogURL,
        transport: any VoiceTransport = URLSessionVoiceTransport(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.folder = folder
        self.catalogURL = catalogURL
        self.transport = transport
        self.now = now
    }

    static func standard(catalogURL: URL = FileVoiceStore.catalogURL) -> FileVoiceStore {
        #if os(tvOS)
            let location = FileManager.SearchPathDirectory.cachesDirectory
        #else
            let location = FileManager.SearchPathDirectory.applicationSupportDirectory
        #endif
        let base =
            FileManager.default.urls(for: location, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return FileVoiceStore(
            folder: base.appending(path: "Voices", directoryHint: .isDirectory),
            catalogURL: catalogURL)
    }

    func catalog(refresh: Bool) async throws -> VoiceCatalog {
        if !refresh, let cached = cachedCatalog(maximumAge: Self.catalogLifetime) {
            return cached
        }
        do {
            let data = try await transport.data(from: catalogURL)
            let catalog = try JSONDecoder().decode(VoiceCatalog.self, from: data)
            try prepareFolder()
            try data.write(to: catalogFile, options: .atomic)
            try JSONEncoder().encode(now()).write(to: catalogDateFile, options: .atomic)
            return catalog
        } catch {
            if let cached = cachedCatalog(maximumAge: nil) { return cached }
            if error is DecodingError { throw TablyError.onFetch }
            throw error
        }
    }

    func installed() -> [InstalledVoice] {
        index.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func install(
        _ voice: Voice, phonemizer: VoicePhonemizer,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> InstalledVoice {
        try prepareFolder()
        let needsPhonemizer = installedPhonemizer != phonemizer.revision
        let total = Double(voice.downloadSize + (needsPhonemizer ? phonemizer.size : 0))
        try ensureSpace(for: voice.downloadSize + (needsPhonemizer ? phonemizer.size * 4 : 0))
        let tracker = ProgressTracker(total: total, report: progress)

        if needsPhonemizer {
            let archive = try await fetch(
                phonemizer.file, named: "phonemizer-\(phonemizer.revision).zip", tracker: tracker)
            try unpackPhonemizer(archive, revision: phonemizer.revision)
        }
        let model = try await fetch(
            voice.model, named: "\(voice.id)-\(voice.revision).onnx", tracker: tracker)
        let tokens = try await fetch(
            voice.tokens, named: "\(voice.id)-\(voice.revision).tokens.txt", tracker: tracker)

        let staging = folder.appending(path: "\(voice.id).new", directoryHint: .isDirectory)
        let manager = FileManager.default
        try? manager.removeItem(at: staging)
        try manager.createDirectory(at: staging, withIntermediateDirectories: true)
        try manager.moveItem(at: model, to: staging.appending(path: Layout.model))
        try manager.moveItem(at: tokens, to: staging.appending(path: Layout.tokens))
        let target = voiceFolder(voice.id)
        if manager.fileExists(atPath: target.path(percentEncoded: false)) {
            _ = try manager.replaceItemAt(target, withItemAt: staging)
        } else {
            try manager.moveItem(at: staging, to: target)
        }

        let installed = InstalledVoice(voice, size: voice.downloadSize, installedAt: now())
        var list = index.filter { $0.id != voice.id }
        list.append(installed)
        try save(list)
        progress(1)
        return installed
    }

    func delete(_ id: String) throws {
        let manager = FileManager.default
        try? manager.removeItem(at: voiceFolder(id))
        let list = index.filter { $0.id != id }
        try save(list)
        if list.isEmpty {
            try? manager.removeItem(at: phonemizerFolder)
            try? manager.removeItem(at: phonemizerRecord)
            try? manager.removeItem(at: downloads)
        }
    }

    func files(for id: String) -> VoiceFiles? {
        guard index.contains(where: { $0.id == id }), installedPhonemizer != nil else {
            return nil
        }
        let voice = voiceFolder(id)
        return VoiceFiles(
            model: voice.appending(path: Layout.model),
            tokens: voice.appending(path: Layout.tokens),
            phonemizer: phonemizerFolder)
    }

    private func fetch(_ file: VoiceFile, named name: String, tracker: ProgressTracker)
        async throws -> URL
    {
        let partial = downloads.appending(path: name + ".part")
        try await transport.download(file.url, to: partial) { bytes in
            tracker.update(name, bytes: bytes)
        }
        guard let digest = Self.sha256(of: partial), digest == file.sha256 else {
            try? FileManager.default.removeItem(at: partial)
            throw TablyError.damagedDownload
        }
        let finished = downloads.appending(path: name)
        try? FileManager.default.removeItem(at: finished)
        try FileManager.default.moveItem(at: partial, to: finished)
        return finished
    }

    private func unpackPhonemizer(_ archive: URL, revision: Int) throws {
        let manager = FileManager.default
        let unpacked = folder.appending(path: "phonemizer.new", directoryHint: .isDirectory)
        try? manager.removeItem(at: unpacked)
        do {
            try ZipArchive(url: archive).extract(to: unpacked)
        } catch {
            try? manager.removeItem(at: unpacked)
            try? manager.removeItem(at: archive)
            throw TablyError.damagedDownload
        }
        let data = Self.dataFolder(in: unpacked) ?? unpacked
        try? manager.removeItem(at: phonemizerFolder)
        try manager.moveItem(at: data, to: phonemizerFolder)
        try? manager.removeItem(at: unpacked)
        try? manager.removeItem(at: archive)
        try JSONEncoder().encode(revision).write(to: phonemizerRecord, options: .atomic)
    }

    private func ensureSpace(for bytes: Int) throws {
        #if os(tvOS)
            let values = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityKey])
            let available = values?.volumeAvailableCapacity
        #else
            let values = try? folder.resourceValues(forKeys: [
                .volumeAvailableCapacityForImportantUsageKey
            ])
            let available = values?.volumeAvailableCapacityForImportantUsage.map(Int.init)
        #endif
        if let available, available < bytes { throw TablyError.notEnoughSpace }
    }

    private func prepareFolder() throws {
        try FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var root = folder
        try? root.setResourceValues(values)
    }

    private func cachedCatalog(maximumAge: TimeInterval?) -> VoiceCatalog? {
        let path = catalogFile.path(percentEncoded: false)
        guard let data = FileManager.default.contents(atPath: path),
            let catalog = try? JSONDecoder().decode(VoiceCatalog.self, from: data)
        else { return nil }
        guard let maximumAge else { return catalog }
        let saved =
            (try? Data(contentsOf: catalogDateFile)).flatMap {
                try? JSONDecoder().decode(Date.self, from: $0)
            } ?? .distantPast
        return now().timeIntervalSince(saved) < maximumAge ? catalog : nil
    }

    private var index: [InstalledVoice] {
        guard let data = try? Data(contentsOf: indexFile) else { return [] }
        return (try? JSONDecoder().decode([InstalledVoice].self, from: data)) ?? []
    }

    private func save(_ list: [InstalledVoice]) throws {
        try JSONEncoder().encode(list).write(to: indexFile, options: .atomic)
    }

    private var installedPhonemizer: Int? {
        (try? Data(contentsOf: phonemizerRecord)).flatMap {
            try? JSONDecoder().decode(Int.self, from: $0)
        }
    }

    private func voiceFolder(_ id: String) -> URL {
        folder.appending(path: id, directoryHint: .isDirectory)
    }

    private var catalogFile: URL { folder.appending(path: "catalog.json") }
    private var catalogDateFile: URL { folder.appending(path: "catalog-date.json") }
    private var indexFile: URL { folder.appending(path: "installed.json") }
    private var phonemizerRecord: URL { folder.appending(path: "phonemizer.json") }
    private var phonemizerFolder: URL {
        folder.appending(path: "phonemizer", directoryHint: .isDirectory)
    }
    private var downloads: URL { folder.appending(path: "Downloads", directoryHint: .isDirectory) }

    static func sha256(of file: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func dataFolder(in folder: URL) -> URL? {
        let manager = FileManager.default
        if manager.fileExists(atPath: folder.appending(path: "phontab").path(percentEncoded: false))
        {
            return folder
        }
        let children =
            (try? manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return children.lazy.compactMap { dataFolder(in: $0) }.first
    }

    private enum Layout {
        static let model = "model.onnx"
        static let tokens = "tokens.txt"
    }
}

private final class ProgressTracker: Sendable {
    private let total: Double
    private let report: @Sendable (Double) -> Void
    private let received = Mutex<[String: Int]>([:])

    init(total: Double, report: @escaping @Sendable (Double) -> Void) {
        self.total = max(total, 1)
        self.report = report
    }

    func update(_ name: String, bytes: Int) {
        let sum = received.withLock { received in
            received[name] = bytes
            return received.values.reduce(0, +)
        }
        report(min(Double(sum) / total, 0.99))
    }
}
