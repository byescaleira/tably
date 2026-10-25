import FeatureCore
import Foundation
import Observation
import TablyDomain
import TablyMarkdown

@MainActor @Observable
public final class ProfileEditorModel {
    public enum Field: Hashable, Sendable {
        case username, email
    }

    public enum Problem: Equatable, Sendable {
        case invalidLink
        case failure(TablyError)
    }

    public var username: String {
        didSet { if username != oldValue { problem = nil } }
    }
    public var bio: String {
        didSet { if bio != oldValue { problem = nil } }
    }
    public var email: String {
        didSet { if email != oldValue { problem = nil } }
    }
    public var notifications: Bool
    public var link = "" {
        didSet { if link != oldValue { problem = nil } }
    }
    public var isShowingConfirmation = false
    public var isConfirmingDiscard = false
    public private(set) var isBusy = false
    public private(set) var problem: Problem?
    public private(set) var isSaved = false
    public private(set) var isLinkResent = false
    public private(set) var preview: MarkdownDocument?
    public private(set) var pendingEmail: String?
    @ObservationIgnored private var original: Account?
    @ObservationIgnored private let session: SessionModel

    public init(session: SessionModel, account: Account? = nil) {
        self.session = session
        let account = account ?? session.account
        original = account
        username = account?.person.username ?? ""
        bio = account?.person.bio ?? ""
        email = account?.email ?? ""
        notifications = account?.notifications ?? true
    }

    public var hasAccount: Bool { original != nil }

    public var accountEmail: String? { original?.email }

    public var trimmedUsername: String { AccountRules.trimmed(username) }

    public var changes: ProfileChanges {
        guard let original else { return ProfileChanges() }
        let newEmail = AccountRules.trimmed(email).lowercased()
        let newBio = String(bio.reversed().drop(while: \.isWhitespace).reversed())
        return ProfileChanges(
            username: trimmedUsername == original.person.username ? nil : trimmedUsername,
            email: newEmail == (original.email?.lowercased() ?? "") ? nil : newEmail,
            bio: newBio == original.person.bio ? nil : newBio,
            notifications: notifications == original.notifications ? nil : notifications)
    }

    public var hasChanges: Bool { !changes.isEmpty }

    public var isBioTooLong: Bool { bio.count > AccountRules.bioLimit }

    public var hasInvalidUsername: Bool {
        !trimmedUsername.isEmpty && !AccountRules.isUsername(trimmedUsername)
    }

    public var canSave: Bool {
        let changes = changes
        return !isBusy && !changes.isEmpty && AccountRules.isUsername(trimmedUsername)
            && !isBioTooLong && (changes.email == nil || AccountRules.isEmail(email))
    }

    public var canConfirm: Bool { !isBusy && !isLinkExpired && EmailLink(link) != nil }

    public var isLinkExpired: Bool { problem == .failure(.linkExpired) }

    public func field(after field: Field) -> Field? {
        field == .username ? .email : nil
    }

    public static let previewDelay = Duration.milliseconds(300)

    public func previewBio() async {
        try? await Task.sleep(for: Self.previewDelay)
        guard !Task.isCancelled else { return }
        await renderPreview()
    }

    #if DEBUG
        public func previewConfirmation(for email: String) {
            pendingEmail = email
            isShowingConfirmation = true
        }
    #endif

    public func renderPreview() async {
        let text = bio
        let parsed = await Task.detached(priority: .userInitiated) {
            MarkdownParser.parse(text)
        }.value
        guard text == bio else { return }
        preview = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : parsed
    }

    public func save() async {
        guard canSave else { return }
        let changes = changes
        isBusy = true
        problem = nil
        defer { isBusy = false }
        do {
            var updated = try await session.repositories.account.updateProfile(changes)
            updated.email = original?.email ?? updated.email
            original = updated
            await session.loadAccount()
        } catch is CancellationError {
            return
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
            return
        }
        if let newEmail = changes.email {
            pendingEmail = newEmail
            link = ""
            isShowingConfirmation = true
        } else {
            isSaved = true
        }
    }

    public func paste(_ text: String?) async {
        link = text ?? ""
        if canConfirm { await confirmEmail() }
    }

    public func confirmEmail() async {
        guard !isBusy else { return }
        guard let parsed = EmailLink(link), parsed.matches(.emailConfirmation) else {
            problem = .invalidLink
            return
        }
        isBusy = true
        problem = nil
        defer { isBusy = false }
        do {
            try await session.repositories.account.confirmEmail(token: parsed.token)
            await session.loadAccount()
            isSaved = true
        } catch is CancellationError {
        } catch TablyError.missingRecord {
            problem = .failure(.linkExpired)
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
        }
    }

    public func sendAnotherLink() async {
        guard !isBusy, let pendingEmail else { return }
        isBusy = true
        problem = nil
        isLinkResent = false
        defer { isBusy = false }
        do {
            _ = try await session.repositories.account.updateProfile(
                ProfileChanges(email: pendingEmail))
            link = ""
            isLinkResent = true
        } catch is CancellationError {
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
        }
    }

    public func requestDiscard() -> Bool {
        guard hasChanges else { return true }
        isConfirmingDiscard = true
        return false
    }
}

#if DEBUG
    extension ProfileEditorModel {
        public static func confirmationSample(session: SessionModel) -> ProfileEditorModel {
            let model = ProfileEditorModel(session: session, account: .sample)
            model.previewConfirmation(for: "new.reader@example.com")
            return model
        }
    }

    extension Account {
        public static var sample: Account {
            var account = Account(
                person: Person(
                    id: "sample", username: "tablyreader",
                    bio: "Reading **TabNews** on every Apple device.\n\n- Swift\n- SwiftUI"))
            account.email = "reader@example.com"
            account.notifications = true
            return account
        }
    }
#endif
