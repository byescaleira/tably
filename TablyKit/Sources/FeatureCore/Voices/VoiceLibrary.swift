import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class VoiceLibrary {
    public enum Phase: Equatable, Sendable {
        case idle, loading, loaded
        case failed(String)
    }

    public private(set) var phase: Phase = .idle
    public private(set) var catalog: VoiceCatalog?
    public private(set) var installed: [String: InstalledVoice] = [:]
    public private(set) var downloads: [String: Double] = [:]
    public private(set) var failures: [String: String] = [:]
    public private(set) var chosen: [VoiceLanguage: String]
    @ObservationIgnored private let store: any VoiceStore
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let appVersion: AppVersion?
    @ObservationIgnored private var tasks: [String: Task<Void, Never>] = [:]

    public init(
        store: any VoiceStore, defaults: UserDefaults = .standard,
        appVersion: AppVersion? = VoiceLibrary.bundleVersion
    ) {
        self.store = store
        self.defaults = defaults
        self.appVersion = appVersion
        let saved = defaults.dictionary(forKey: Key.chosen) as? [String: String] ?? [:]
        chosen = Dictionary(
            uniqueKeysWithValues: saved.compactMap { language, id in
                VoiceLanguage(rawValue: language).map { ($0, id) }
            })
    }

    public nonisolated static var bundleVersion: AppVersion? {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String).flatMap(
            AppVersion.init)
    }

    public var items: [VoiceItem] {
        VoiceItem.shelf(
            catalog: catalog?.available(on: appVersion) ?? [], installed: installed,
            downloads: downloads, failures: failures, chosen: chosen)
    }

    public var installedSize: Int { installed.values.reduce(0) { $0 + $1.size } }

    public func chosenVoice(for language: VoiceLanguage) -> InstalledVoice? {
        chosen[language].flatMap { installed[$0] }
    }

    public func load(refresh: Bool = false) async {
        if catalog == nil { phase = .loading }
        installed = Dictionary(
            uniqueKeysWithValues: await store.installed().map { ($0.id, $0) })
        for voice in installed.values.sorted(by: { $0.installedAt < $1.installedAt })
        where chosenVoice(for: voice.language) == nil {
            choose(voice.id, for: voice.language)
        }
        do {
            catalog = try await store.catalog(refresh: refresh)
            phase = .loaded
        } catch {
            if catalog == nil { phase = .failed(Self.message(for: error)) }
        }
    }

    @discardableResult
    public func install(_ voice: Voice) -> Task<Void, Never>? {
        guard let phonemizer = catalog?.phonemizer, tasks[voice.id] == nil else { return nil }
        failures[voice.id] = nil
        downloads[voice.id] = 0
        let task = Task { [store] in
            do {
                let installed = try await store.install(voice, phonemizer: phonemizer) { value in
                    Task { @MainActor in self.report(value, for: voice.id) }
                }
                finish(installed)
            } catch is CancellationError {
                downloads[voice.id] = nil
            } catch {
                downloads[voice.id] = nil
                failures[voice.id] = Self.message(for: error)
            }
            tasks[voice.id] = nil
        }
        tasks[voice.id] = task
        return task
    }

    public func cancel(_ id: String) {
        tasks[id]?.cancel()
    }

    public func delete(_ id: String) async {
        cancel(id)
        try? await store.delete(id)
        guard let removed = installed.removeValue(forKey: id) else { return }
        if chosen[removed.language] == id {
            choose(
                installed.values.first { $0.language == removed.language }?.id,
                for: removed.language)
        }
    }

    public func choose(_ id: String) {
        guard let voice = installed[id] else { return }
        choose(id, for: voice.language)
    }

    private func choose(_ id: String?, for language: VoiceLanguage) {
        chosen[language] = id
        defaults.set(
            Dictionary(uniqueKeysWithValues: chosen.map { ($0.key.rawValue, $0.value) }),
            forKey: Key.chosen)
    }

    private func report(_ value: Double, for id: String) {
        guard let current = downloads[id], value >= current + 0.01 || value >= 1 else { return }
        downloads[id] = min(value, 1)
    }

    private func finish(_ voice: InstalledVoice) {
        downloads[voice.id] = nil
        installed[voice.id] = voice
        if chosenVoice(for: voice.language) == nil { choose(voice.id, for: voice.language) }
    }

    private static func message(for error: any Error) -> String {
        (error as? TablyError)?.errorDescription ?? TablyError.onFetch.errorDescription ?? ""
    }

    private enum Key {
        static let chosen = "tably.voices.chosen"
    }
}
