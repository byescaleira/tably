import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown

extension ContentModel {
    public static var platformSupportsTranslation: Bool {
        #if os(iOS) || os(macOS)
            true
        #else
            false
        #endif
    }

    public func translationState(of target: TranslationTarget) -> TranslationState {
        translationStates[target] ?? .original
    }

    public func canTranslate(_ target: TranslationTarget) -> Bool {
        guard supportsTranslation, isTranslationOn(), let source = languages[target]?.languageCode
        else {
            return false
        }
        return source != appLanguage().languageCode
    }

    public var pendingLanguages: TranslationLanguages? {
        guard let target = translationQueue.first, let source = languages[target] else {
            return nil
        }
        return TranslationLanguages(source: source, target: appLanguage())
    }

    public func translate(_ target: TranslationTarget) {
        guard canTranslate(target), translationState(of: target) != .translating else { return }
        if hasTranslation(target) {
            translationStates[target] = .translated
            return
        }
        translationStates[target] = .translating
        let isIdle = translationQueue.isEmpty
        translationQueue.append(target)
        if isIdle { translationRequest += 1 }
    }

    public func showOriginal(_ target: TranslationTarget) {
        guard translationState(of: target) != .translating else { return }
        translationStates[target] = .original
    }

    public func translatePending(with translator: some ContentTranslator) async {
        guard !isTranslatingQueue else { return }
        dropTargetsWithoutLanguage()
        guard let languages = pendingLanguages else { return }
        isTranslatingQueue = true
        defer { isTranslatingQueue = false }
        while let target = translationQueue.first, pendingLanguages == languages {
            guard !Task.isCancelled else {
                cancelQueue()
                return
            }
            await translateOne(target, with: translator)
            translationQueue.removeFirst()
            dropTargetsWithoutLanguage()
        }
        if !translationQueue.isEmpty { translationRequest += 1 }
    }

    public var displayedTitle: String {
        isShowingTranslation(of: .post) ? translatedTitle ?? title : title
    }

    public var displayedDocument: MarkdownDocument? {
        isShowingTranslation(of: .post) ? translatedDocument ?? document : document
    }

    public func displayedDocument(of row: CommentRow) -> MarkdownDocument? {
        guard !row.isBlocked else { return nil }
        return isShowingTranslation(of: .comment(row.id))
            ? translatedComments[row.id] ?? document(of: row) : document(of: row)
    }

    func isShowingTranslation(of target: TranslationTarget) -> Bool {
        translationState(of: target) == .translated && supportsTranslation && isTranslationOn()
    }

    func forgetTranslation(of target: TranslationTarget) {
        guard translationState(of: target) != .translating else { return }
        translationStates[target] = nil
        switch target {
        case .post:
            translatedTitle = nil
            translatedDocument = nil
        case .comment(let id):
            translatedComments[id] = nil
        }
    }

    private func translateOne(_ target: TranslationTarget, with translator: some ContentTranslator)
        async
    {
        let source = TranslationSource(
            title: translatableTitle(of: target), document: sourceDocument(of: target))
        do {
            let translations = try await translator.translate(source.texts)
            guard
                source
                    == TranslationSource(
                        title: translatableTitle(of: target), document: sourceDocument(of: target))
            else {
                translationStates[target] = .original
                return
            }
            store(source.translated(translations), for: target)
            translationStates[target] = .translated
        } catch is CancellationError {
            translationStates[target] = .original
        } catch {
            translationStates[target] = .failed
        }
    }

    private func dropTargetsWithoutLanguage() {
        while let target = translationQueue.first, languages[target] == nil {
            translationStates[target] = .original
            translationQueue.removeFirst()
        }
    }

    private func cancelQueue() {
        for target in translationQueue { translationStates[target] = .original }
        translationQueue.removeAll()
    }

    private func hasTranslation(_ target: TranslationTarget) -> Bool {
        switch target {
        case .post: translatedDocument != nil
        case .comment(let id): translatedComments[id] != nil
        }
    }

    private func translatableTitle(of target: TranslationTarget) -> String? {
        guard target == .post, !isComment, title.contains(where: \.isLetter) else { return nil }
        return title
    }

    private func sourceDocument(of target: TranslationTarget) -> MarkdownDocument {
        let empty = MarkdownDocument(blocks: [])
        return switch target {
        case .post: document ?? empty
        case .comment(let id): commentDocuments[id] ?? empty
        }
    }

    private func store(_ translated: TranslationSource, for target: TranslationTarget) {
        switch target {
        case .post:
            translatedTitle = translated.title
            translatedDocument = translated.document
        case .comment(let id):
            translatedComments[id] = translated.document
        }
    }
}

struct TranslationSource: Equatable {
    let title: String?
    let document: MarkdownDocument

    var texts: [String] {
        (title.map { [$0] } ?? []) + document.translatableTexts
    }

    func translated(_ translations: [String]) -> TranslationSource {
        let body = title == nil ? translations : Array(translations.dropFirst())
        return TranslationSource(
            title: title.map { translations.first ?? $0 }, document: document.translated(body))
    }
}

extension ContentModel {
    public var translateTitle: String { String(appLocalized: "Translate") }

    public var seeOriginalTitle: String { String(appLocalized: "See Original") }

    public var translatingLabel: String { String(appLocalized: "Translating…") }

    public func translatedFromText(_ target: TranslationTarget) -> String? {
        guard let code = languages[target]?.languageCode?.identifier,
            let name = Locale.app.localizedString(forLanguageCode: code)
        else { return nil }
        return String(appLocalized: "Translated from \(name)")
    }

    public func translationFailureText(_ target: TranslationTarget) -> String {
        switch target {
        case .post: String(appLocalized: "Couldn't translate this post.")
        case .comment: String(appLocalized: "Couldn't translate this comment.")
        }
    }
}
