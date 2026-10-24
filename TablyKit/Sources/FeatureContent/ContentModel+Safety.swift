import FeatureCore
import Foundation
import TablyDomain

extension ContentModel {
    public enum SafetyNotice: Equatable, Sendable {
        case hidden
        case blocked(String)
    }

    public var safetyNotice: SafetyNotice? {
        guard let library, let publication, phase == .loaded else { return nil }
        if library.isBlocked(publication.reference.username) {
            return .blocked(publication.reference.username)
        }
        return !isComment && library.isHidden(publication.reference) ? .hidden : nil
    }

    public var canModeratePost: Bool {
        #if os(tvOS)
            false
        #else
            library != nil && phase == .loaded && publication != nil && ownPostID == nil
                && !isPostDeleted
        #endif
    }

    public var canHidePost: Bool { canModeratePost && !isComment }

    public func canBlock(_ username: String?) -> Bool {
        #if os(tvOS)
            false
        #else
            guard let username, library != nil else { return false }
            return username.lowercased() != session?.account?.person.username.lowercased()
        #endif
    }

    public func hidePost() async {
        guard let publication else { return }
        await library?.hide(publication)
    }

    public func block(_ username: String) {
        library?.askToBlock(username)
    }

    public func liftSafetyNotice() async {
        switch safetyNotice {
        case .hidden: await library?.showAgain(reference)
        case .blocked(let username): await library?.unblock(username)
        case nil: break
        }
    }

    public var hidePostTitle: String { String(appLocalized: "Hide Post") }

    public func blockTitle(_ username: String) -> String {
        String(appLocalized: "Block @\(username)")
    }

    public var safetyNoticeTitle: String {
        switch safetyNotice {
        case .blocked(let username): String(appLocalized: "You Blocked @\(username)")
        case .hidden, nil: String(appLocalized: "You Hid This Post")
        }
    }

    public var safetyNoticeMessage: String {
        switch safetyNotice {
        case .blocked:
            String(appLocalized: "Their posts and comments stay hidden in Tably on your devices.")
        case .hidden, nil:
            String(appLocalized: "It stays out of your lists in Tably on your devices.")
        }
    }

    public var safetyNoticeAction: String {
        switch safetyNotice {
        case .blocked: String(appLocalized: "Unblock")
        case .hidden, nil: String(appLocalized: "Show Again")
        }
    }
}
