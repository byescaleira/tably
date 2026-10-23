import FeatureCore
import Foundation
import TablyDomain

extension ComposeModel {
    public var isPost: Bool {
        switch target {
        case .newPost: true
        case .reply: false
        case .edit(_, let isComment): !isComment
        }
    }

    public var isEditingPublished: Bool { original != nil }

    public var isOriginalMissing: Bool {
        guard case .edit = target, sentDraft == nil else { return false }
        return original == nil && loadFailure != nil
    }

    public var isLocked: Bool { isSending || isLoadingOriginal }

    public var showsPostFields: Bool { isPost && !isLoadingOriginal }

    public var showsTabNewsDraft: Bool {
        guard case .edit = target else { return isPost }
        return isTabNewsDraft
    }

    public var isTabNewsDraft: Bool { sentDraft != nil }

    public var isSending: Bool { submission != nil }

    public var isPublishing: Bool { submission == .publishing }

    public var isSavingToTabNews: Bool { submission == .savingDraft }

    public var initialFocus: Field? { hasText ? nil : firstField }

    public var textKey: [String] { [title, sourceURL, body] }

    public func draft(_ status: PublicationDraft.Status = .published) -> PublicationDraft {
        PublicationDraft(
            parentID: target.parentID ?? original?.parentID, title: isPost ? title : "",
            body: body,
            sourceURL: isPost ? sourceURL : "", status: status)
    }

    public var isBodyTooLong: Bool { draft().problems.contains(.bodyTooLong) }

    public var isTitleTooLong: Bool { draft().problems.contains(.titleTooLong) }

    public var hasInvalidSource: Bool { draft().problems.contains(.invalidSourceURL) }

    public var canSend: Bool { !isLocked && !isOriginalMissing && draft().isValid }

    public var canSaveToTabNews: Bool { showsTabNewsDraft && canSend }

    public var hasText: Bool { !draft().trimmedBody.isEmpty || !draft().trimmedTitle.isEmpty }

    public var firstField: Field { isPost && title.isEmpty ? .title : .body }
}
