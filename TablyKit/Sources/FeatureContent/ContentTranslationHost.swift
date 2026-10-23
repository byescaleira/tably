import SwiftUI
import TablyDomain

#if os(iOS) || os(macOS)
    import Translation

    struct SessionTranslator: ContentTranslator, @unchecked Sendable {
        let session: TranslationSession

        func translate(_ texts: [String]) async throws -> [String] {
            guard !texts.isEmpty else { return [] }
            let requests = texts.indices.map {
                TranslationSession.Request(sourceText: texts[$0], clientIdentifier: String($0))
            }
            let responses = try await session.translations(from: requests)
            let translated = Dictionary(
                responses.compactMap { response in
                    response.clientIdentifier.map { ($0, response.targetText) }
                },
                uniquingKeysWith: { first, _ in first })
            return texts.indices.map { translated[String($0)] ?? texts[$0] }
        }
    }

    #if DEBUG
        struct SampleTranslator: ContentTranslator {
            static let launchKey = "tably.developer.sampleTranslation"
            static let failureValue = "fail"

            let fails = UserDefaults.standard.string(forKey: launchKey) == failureValue

            func translate(_ texts: [String]) async throws -> [String] {
                guard !fails else { throw TablyError.onFetch }
                return texts.map { $0.uppercased() }
            }
        }
    #endif

    private struct TranslationHost: ViewModifier {
        @Environment(ContentModel.self) private var model
        @State private var configuration: TranslationSession.Configuration?

        func body(content: Content) -> some View {
            content
                .translationTask(configuration) { session in
                    await model.translatePending(with: SessionTranslator(session: session))
                }
                .onChange(of: model.translationRequest) { configure() }
        }

        private func configure() {
            #if DEBUG
                if UserDefaults.standard.string(forKey: SampleTranslator.launchKey) != nil {
                    Task { await model.translatePending(with: SampleTranslator()) }
                    return
                }
            #endif
            guard let languages = model.pendingLanguages else { return }
            guard configuration?.source == languages.source,
                configuration?.target == languages.target
            else {
                configuration = TranslationSession.Configuration(
                    source: languages.source, target: languages.target)
                return
            }
            configuration?.invalidate()
        }
    }
#endif

extension View {
    func contentTranslation() -> some View {
        #if os(iOS) || os(macOS)
            modifier(TranslationHost())
        #else
            self
        #endif
    }
}
