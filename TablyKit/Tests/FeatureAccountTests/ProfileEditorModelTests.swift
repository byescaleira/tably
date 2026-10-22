import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureAccount

@MainActor
struct ProfileEditorModelTests {
    private let token = "8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e"

    private func editor(_ stub: StubAccount) async throws -> (ProfileEditorModel, SessionModel) {
        var account = StubAccount.account()
        account.person.bio = "Criador do **TabNews**"
        account.email = "filipe@tabnews.com.br"
        account.notifications = true
        stub.currentResult = .success(account)
        let session = SessionModel(repositories: try stub.repositories())
        await session.apply(.signedIn)
        return (ProfileEditorModel(session: session), session)
    }

    @Test func startsWithTheAccountAndNothingToSave() async throws {
        let (editor, _) = try await editor(StubAccount())
        #expect(editor.hasAccount)
        #expect(editor.username == "filipe")
        #expect(editor.email == "filipe@tabnews.com.br")
        #expect(!editor.hasChanges)
        #expect(!editor.canSave)
        #expect(editor.requestDiscard())
        #expect(editor.usernameFooter.contains("tabnews.com.br/filipe"))
    }

    @Test func savesOnlyWhatChanged() async throws {
        let stub = StubAccount()
        let (editor, session) = try await editor(stub)
        editor.bio = "Nova bio  \n"
        editor.notifications = false
        #expect(editor.canSave)
        await editor.save()
        #expect(stub.updates == [ProfileChanges(bio: "Nova bio", notifications: false)])
        #expect(editor.isSaved)
        #expect(!editor.isShowingConfirmation)
        #expect(session.account?.person.bio == "Nova bio")
    }

    @Test func aTakenUsernameStaysUnderTheField() async throws {
        let stub = StubAccount()
        stub.updateResult = .failure(.usernameUnavailable)
        let (editor, _) = try await editor(stub)
        editor.username = "ana"
        await editor.save()
        #expect(!editor.isSaved)
        #expect(editor.usernameError == TablyError.usernameUnavailable.errorDescription)
        #expect(editor.problemMessage == nil)
        editor.username = "filipe"
        #expect(editor.usernameError == nil)
        editor.username = "fi lipe"
        #expect(editor.usernameError?.isEmpty == false)
        #expect(!editor.canSave)
    }

    @Test func aLongBioCannotBeSaved() async throws {
        let (editor, _) = try await editor(StubAccount())
        editor.bio = String(repeating: "a", count: AccountRules.bioLimit + 1)
        #expect(editor.isBioTooLong)
        #expect(editor.bioError?.isEmpty == false)
        #expect(!editor.canSave)
        #expect(
            editor.bioCounterLabel.contains(AccountRules.bioLimit.formatted(.number.locale(.app))))
    }

    @Test func thePreviewFollowsTheBio() async throws {
        let (editor, _) = try await editor(StubAccount())
        await editor.previewBio()
        #expect(editor.preview != nil)
        #expect(editor.emailSectionFooter.contains(editor.notificationsFooter))
        editor.bio = "  "
        await editor.renderPreview()
        #expect(editor.preview == nil)
    }

    @Test func aNewEmailAsksForTheConfirmationLink() async throws {
        let stub = StubAccount()
        let (editor, _) = try await editor(stub)
        editor.email = " Ana@TabNews.com.br "
        await editor.save()
        #expect(stub.updates.first?.email == "ana@tabnews.com.br")
        #expect(editor.isShowingConfirmation)
        #expect(!editor.isSaved)
        #expect(editor.confirmationInstructions.contains("ana@tabnews.com.br"))
        await editor.paste("https://www.tabnews.com.br/perfil/confirmar-email/\(token)")
        #expect(stub.confirmed == [token])
        #expect(editor.isSaved)
    }

    @Test func aWrongOrExpiredConfirmationLinkOffersAnotherOne() async throws {
        let stub = StubAccount()
        stub.confirmResult = .failure(.linkExpired)
        let (editor, _) = try await editor(stub)
        editor.email = "ana@tabnews.com.br"
        await editor.save()
        await editor.paste("https://www.tabnews.com.br/cadastro/ativar/\(token)")
        #expect(editor.problem == .invalidLink)
        #expect(stub.confirmed.isEmpty)
        await editor.paste(token)
        #expect(editor.isLinkExpired)
        #expect(!editor.canConfirm)
        await editor.sendAnotherLink()
        #expect(stub.updates.last == ProfileChanges(email: "ana@tabnews.com.br"))
        #expect(editor.resentMessage?.contains("ana@tabnews.com.br") == true)
    }

    @Test func aTakenEmailShowsUnderTheEmail() async throws {
        let stub = StubAccount()
        stub.confirmResult = .failure(.emailUnavailable)
        let (editor, _) = try await editor(stub)
        editor.email = "ana@tabnews.com.br"
        await editor.save()
        await editor.paste(token)
        #expect(editor.emailError == TablyError.emailUnavailable.errorDescription)
    }

    @Test func leavingWithChangesAsksFirst() async throws {
        let (editor, _) = try await editor(StubAccount())
        editor.notifications = false
        #expect(!editor.requestDiscard())
        #expect(editor.isConfirmingDiscard)
    }

    @Test func deletingWritesToTheTabNewsTeam() async throws {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        let session = SessionModel(repositories: try stub.repositories())
        let account = AccountModel(session: session)
        #expect(account.deletionURL == nil)
        await session.apply(.signedIn)
        let url = try #require(account.deletionURL)
        #expect(url.scheme == "mailto")
        #expect(url.absoluteString.contains(AccountModel.deletionAddress))
        #expect(url.absoluteString.contains("filipe"))
        account.confirmDeletion()
        #expect(account.isConfirmingDeletion)
        #expect(account.deletionGuideMessage.contains(AccountModel.deletionAddress))
        account.closeDeletion()
        #expect(!account.isConfirmingDeletion)
    }
}
