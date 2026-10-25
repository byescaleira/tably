import Foundation
import Observation
import SwiftUI
import TablyDomain

public enum SavedStatus: Sendable, Equatable {
    case downloading, downloaded, waiting, failed
}

@MainActor @Observable
public final class SavedLibrary {
    public private(set) var records: [SavedRecord] = []
    public private(set) var statuses: [String: SavedStatus] = [:]
    public private(set) var imageFiles: [String: URL] = [:]
    public private(set) var size: Int64 = 0
    public private(set) var isLoaded = false
    @ObservationIgnored private let store: any SavedStore
    @ObservationIgnored private let offline: any OfflineStore
    @ObservationIgnored private let publications: any PublicationRepository
    @ObservationIgnored private let loader: @Sendable (URL) async throws -> Data
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        store: any SavedStore, offline: any OfflineStore,
        publications: any PublicationRepository,
        loader: @escaping @Sendable (URL) async throws -> Data = SavedLibrary.download,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.store = store
        self.offline = offline
        self.publications = publications
        self.loader = loader
        self.now = now
    }

    nonisolated static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 60
        configuration.allowsExpensiveNetworkAccess = false
        configuration.allowsConstrainedNetworkAccess = false
        return URLSession(configuration: configuration)
    }()

    public nonisolated static func download(_ url: URL) async throws -> Data {
        let (bytes, response) = try await session.bytes(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
            http.mimeType?.lowercased().hasPrefix("image/") == true,
            response.expectedContentLength <= Int64(SavedImages.maxBytes)
        else { throw TablyError.onFetch }
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            if data.count > SavedImages.maxBytes { throw TablyError.onFetch }
        }
        return data
    }

    public func load() async {
        records = await store.saved()
        let downloaded = await removeOrphans()
        for record in records {
            let key = record.reference.key
            if statuses[key] != .downloading {
                statuses[key] = downloaded.contains(key) ? .downloaded : .waiting
            }
        }
        isLoaded = true
        await refreshFiles()
        await downloadMissing()
    }

    public func isSaved(_ reference: PublicationReference) -> Bool {
        records.contains { $0.reference == reference }
    }

    public func status(of reference: PublicationReference) -> SavedStatus? {
        statuses[reference.key]
    }

    public func toggle(_ publication: Publication) async {
        if isSaved(publication.reference) {
            await remove(publication.reference)
        } else {
            await save(publication)
        }
    }

    public func save(_ publication: Publication) async {
        let record = SavedRecord(publication: publication, savedAt: now())
        records.removeAll { $0.reference == publication.reference }
        records.insert(record, at: 0)
        await store.save(record)
        await download(publication.reference)
    }

    public func remove(_ reference: PublicationReference) async {
        records.removeAll { $0.reference == reference }
        statuses[reference.key] = nil
        await store.removeSaved(reference)
        await offline.remove(reference)
        await refreshFiles()
    }

    public func removeAll() async {
        for record in records { await store.removeSaved(record.reference) }
        records = []
        statuses = [:]
        await offline.removeAll()
        await refreshFiles()
    }

    public func downloadMissing() async {
        for record in records where [.waiting, .failed].contains(statuses[record.reference.key]) {
            await download(record.reference)
        }
    }

    public func download(_ reference: PublicationReference) async {
        let key = reference.key
        guard statuses[key] != .downloading else { return }
        statuses[key] = .downloading
        do {
            let publication = try await publications.publication(reference)
            let comments = (try? await publications.comments(of: reference)) ?? []
            let text = ([publication.body ?? ""] + comments.flatMap(Self.bodies)).joined(
                separator: "\n")
            var images: [String: Data] = [:]
            var names: [String: String] = [:]
            var missesNetwork = false
            var total = 0
            for source in SavedImages.urls(in: text) {
                guard let url = URL(string: source) else { continue }
                do {
                    let data = try await loader(url)
                    guard total + data.count <= SavedImages.maxTotalBytes else { break }
                    total += data.count
                    let name = SavedImages.name(of: source)
                    images[name] = data
                    names[source] = name
                } catch {
                    missesNetwork = missesNetwork || Self.isOffline(error)
                }
            }
            let post = OfflinePost(
                publication: publication, comments: comments, images: names,
                downloadedAt: now())
            try await offline.write(post, images: images)
            guard isSaved(reference) else { return await offline.remove(reference) }
            statuses[key] = missesNetwork ? .waiting : .downloaded
        } catch TablyError.offline {
            statuses[key] = isSaved(reference) ? .waiting : nil
        } catch {
            statuses[key] = isSaved(reference) ? .failed : nil
        }
        await refreshFiles()
    }

    public func refresh() async {
        guard isLoaded else { return await load() }
        let stored = await store.saved()
        records = stored
        _ = await removeOrphans()
        for record in stored where statuses[record.reference.key] == nil {
            statuses[record.reference.key] = .waiting
        }
        await downloadMissing()
    }

    private func removeOrphans() async -> Set<String> {
        var downloaded = await offline.downloaded()
        let keys = Set(records.map(\.reference.key))
        for key in downloaded.subtracting(keys) {
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            await offline.remove(PublicationReference(username: parts[0], slug: parts[1]))
            downloaded.remove(key)
        }
        return downloaded
    }

    nonisolated static func isOffline(_ error: any Error) -> Bool {
        if case TablyError.offline = error { return true }
        guard let error = error as? URLError else { return false }
        return [
            .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost,
            .cannotConnectToHost, .dataNotAllowed,
        ].contains(error.code)
    }

    public func imageFile(for source: String) -> URL? {
        imageFiles[SavedImages.name(of: source)]
    }

    private func refreshFiles() async {
        imageFiles = await offline.imageFiles()
        size = await offline.size()
    }

    private static func bodies(_ node: CommentNode) -> [String] {
        switch node {
        case .comment(let publication, let replies):
            [publication.body ?? ""] + replies.flatMap(bodies)
        case .hidden(_, let replies):
            replies.flatMap(bodies)
        }
    }
}

extension EnvironmentValues {
    @Entry public var savedImageFiles: [String: URL] = [:]
}
