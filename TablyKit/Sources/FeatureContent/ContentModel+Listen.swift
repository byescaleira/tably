import FeatureCore
import Foundation
import TablyDomain

extension ContentModel {
    public var listenTitle: String { String(appLocalized: "Listen") }

    public var pauseTitle: String { String(appLocalized: "Pause") }

    public var canListen: Bool {
        phase == .loaded && publication != nil && !isComment && !isPostDeleted
    }

    public func makeSpeechScript() -> SpeechScript? {
        guard canListen else { return nil }
        return SpeechScript(
            reference: reference, title: displayedTitle, author: author,
            document: displayedDocument, comments: speechComments)
    }

    var speechComments: [SpeechComment] {
        commentRows(maximumIndent: .max).compactMap { row in
            row.author.map {
                SpeechComment(
                    author: $0, isReply: row.depth > 0, document: displayedDocument(of: row))
            }
        }
    }
}
