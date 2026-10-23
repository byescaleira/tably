#if DEBUG
    import Foundation

    extension VoiceCatalog {
        public static let sample = VoiceCatalog(
            phonemizer: VoicePhonemizer(
                url: sampleURL("https://example.com/voices/espeak-ng-data.zip"),
                size: 9_037_020, sha256: String(repeating: "0", count: 64), revision: 1),
            voices: [
                .sample(
                    "luna-pt", revision: 1, name: "Luna", language: .portuguese, style: "Calm",
                    kind: .character, size: 63_531_507),
                .sample(
                    "rafa-pt", revision: 1, name: "Rafa", language: .portuguese,
                    style: "Friendly", kind: .recording, size: 63_204_118),
                .sample(
                    "ada-en", revision: 2, name: "Ada", language: .english, style: "Clear",
                    kind: .recording, size: 61_872_455),
                .sample(
                    "byte-en", revision: 1, name: "Captain Byte", language: .english,
                    style: "Playful", kind: .character, size: 64_008_311),
            ])

        public static let sampleInstalled = [
            InstalledVoice(
                Voice.sample(
                    "ada-en", revision: 1, name: "Ada", language: .english, style: "Clear",
                    kind: .recording, size: 61_870_002),
                size: 61_870_002, installedAt: Date(timeIntervalSince1970: 1_790_000_000))
        ]
    }

    private func sampleURL(_ address: String) -> URL {
        guard let url = URL(string: address) else {
            preconditionFailure("Invalid sample \(address)")
        }
        return url
    }

    extension Voice {
        static func sample(
            _ id: String, revision: Int, name: String, language: VoiceLanguage, style: String,
            kind: Kind, size: Int
        ) -> Voice {
            let base = "https://example.com/voices/\(id)-\(revision)"
            let hash = String(repeating: "0", count: 64)
            return Voice(
                id: id, revision: revision, name: name, language: language, style: style,
                kind: kind,
                model: VoiceFile(url: sampleURL(base + ".onnx"), size: size, sha256: hash),
                tokens: VoiceFile(url: sampleURL(base + ".tokens.txt"), size: 940, sha256: hash),
                preview: VoiceFile(
                    url: sampleURL(base + ".preview.m4a"), size: 36_932, sha256: hash))
        }
    }
#endif
