import AVFoundation
import Foundation
import TablyDomain

struct DeviceVoiceStore: VoiceStore {
    let directory: URL

    static func standard() -> DeviceVoiceStore {
        let base =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first ?? FileManager.default.temporaryDirectory
        return DeviceVoiceStore(
            directory: base.appending(path: "Voices/Own", directoryHint: .isDirectory))
    }

    func voices() async -> [Voice] { BundledVoiceStore.list() }

    func ownVoices() async -> [OwnVoice] { list() }

    func createVoice(named name: String, reference: [Float]) async throws -> OwnVoice {
        try create(named: name, reference: reference)
    }

    func installVoiceFile(_ file: URL, of id: String, language: VoiceLanguage) async throws {
        try install(file, of: id, language: language)
    }

    func renameVoice(_ id: String, to name: String) async throws {
        try rename(id, to: name)
    }

    func deleteVoice(_ id: String) async throws {
        delete(id)
    }

    func list() -> [OwnVoice] {
        let folders =
            (try? FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: nil)) ?? []
        return folders.compactMap(read).sorted { $0.created < $1.created }
    }

    func create(named name: String, reference: [Float]) throws -> OwnVoice {
        guard list().count < OwnVoice.limit else { throw TablyError.notAllowed }
        let id = UUID().uuidString.lowercased()
        let folder = folder(of: id)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        excludeFromBackup()
        let file = folder.appending(path: Self.referenceName)
        do {
            try Self.write(reference, to: file)
            let details = Details(name: name, created: .now)
            try JSONEncoder().encode(details).write(
                to: folder.appending(path: Self.detailsName), options: .atomic)
            return OwnVoice(id: id, name: name, created: details.created, reference: file)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw TablyError.persistence(error.localizedDescription)
        }
    }

    func install(_ file: URL, of id: String, language: VoiceLanguage) throws {
        defer { try? FileManager.default.removeItem(at: file) }
        guard details(of: id) != nil else { throw TablyError.missingRecord }
        let target = voiceFile(of: id, language: language)
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.moveItem(at: file, to: target)
    }

    func rename(_ id: String, to name: String) throws {
        guard var details = details(of: id) else { throw TablyError.missingRecord }
        details.name = name
        try JSONEncoder().encode(details).write(
            to: folder(of: id).appending(path: Self.detailsName), options: .atomic)
    }

    func delete(_ id: String) {
        try? FileManager.default.removeItem(at: folder(of: id))
    }

    func referenceData(of id: String) -> Data? {
        try? Data(contentsOf: folder(of: id).appending(path: Self.referenceName))
    }

    func restore(_ record: VoiceBackupRecord) throws {
        let folder = folder(of: record.id)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        excludeFromBackup()
        do {
            try record.reference.write(
                to: folder.appending(path: Self.referenceName), options: .atomic)
            let details = Details(name: record.name, created: record.created)
            try JSONEncoder().encode(details).write(
                to: folder.appending(path: Self.detailsName), options: .atomic)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }

    func voiceFile(of id: String, language: VoiceLanguage) -> URL {
        folder(of: id).appending(path: "\(language.rawValue).bin")
    }

    private func details(of id: String) -> Details? {
        guard let data = try? Data(contentsOf: folder(of: id).appending(path: Self.detailsName))
        else { return nil }
        return try? JSONDecoder().decode(Details.self, from: data)
    }

    private func read(_ folder: URL) -> OwnVoice? {
        let id = folder.lastPathComponent
        guard let details = details(of: id) else {
            try? FileManager.default.removeItem(at: folder)
            return nil
        }
        var files: [VoiceLanguage: URL] = [:]
        for language in VoiceLanguage.allCases {
            let file = voiceFile(of: id, language: language)
            if FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) {
                files[language] = file
            }
        }
        return OwnVoice(
            id: id, name: details.name, created: details.created,
            reference: folder.appending(path: Self.referenceName), files: files)
    }

    private func folder(of id: String) -> URL {
        directory.appending(path: id, directoryHint: .isDirectory)
    }

    private func excludeFromBackup() {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var folder = directory
        try? folder.setResourceValues(values)
    }

    static func write(_ samples: [Float], to file: URL) throws {
        guard
            let format = AVAudioFormat(
                commonFormat: .pcmFormatFloat32, sampleRate: Double(SpeechFrame.sampleRate),
                channels: 1, interleaved: false),
            let buffer = AVAudioPCMBuffer(
                pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
            let channel = buffer.floatChannelData?[0]
        else { throw TablyError.onSave }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            guard let base = source.baseAddress else { return }
            channel.update(from: base, count: source.count)
        }
        let output = try AVAudioFile(
            forWriting: file, settings: format.settings, commonFormat: .pcmFormatFloat32,
            interleaved: false)
        try output.write(from: buffer)
    }

    private static let referenceName = "reference.caf"
    private static let detailsName = "voice.json"

    private struct Details: Codable {
        var name: String
        var created: Date
    }
}
