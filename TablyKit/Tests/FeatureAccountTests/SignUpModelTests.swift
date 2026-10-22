import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureAccount

@MainActor
struct SignUpModelTests {
    private func filled(_ stub: StubAccount) throws -> SignUpModel {
        let signUp = SignUpModel(repositories: try stub.repositories())
        signUp.username = " filipe "
        signUp.email = "filipe@tabnews.com.br"
        signUp.password = "12345678"
        return signUp
    }

    @Test func checksTheUsernameAsItIsTyped() throws {
        let signUp = SignUpModel(repositories: try StubAccount().repositories())
        #expect(signUp.usernameError == nil)
        signUp.username = "fi lipe"
        #expect(signUp.usernameError?.isEmpty == false)
        signUp.username = String(repeating: "a", count: 31)
        #expect(signUp.usernameError?.isEmpty == false)
        signUp.username = "filipe"
        #expect(signUp.usernameError == nil)
        #expect(signUp.usernameCounter.hasPrefix("6"))
        #expect(signUp.usernameCounterLabel.contains("6"))
        #expect(signUp.usernameCounterLabel.contains("30"))
        #expect(signUp.field(after: .username) == .email)
        #expect(signUp.field(after: .password) == nil)
    }

    @Test func createsTheAccountAndAsksForTheLink() async throws {
        let stub = StubAccount()
        let signUp = try filled(stub)
        #expect(signUp.canSubmit)
        await signUp.signUp()
        #expect(stub.signUpCalls == ["filipe"])
        #expect(signUp.isShowingActivation)
        #expect(signUp.activation?.email == "filipe@tabnews.com.br")
        #expect(signUp.activation?.hasCredentials == true)
        signUp.isShowingActivation = false
        #expect(signUp.activation == nil)
    }

    @Test func aTakenUsernameStaysUnderTheField() async throws {
        let stub = StubAccount()
        stub.signUpResult = .failure(.usernameUnavailable)
        let signUp = try filled(stub)
        await signUp.signUp()
        #expect(!signUp.isAwaitingActivation)
        #expect(signUp.usernameError == TablyError.usernameUnavailable.errorDescription)
        #expect(signUp.credentialsError == nil)
        signUp.username = "filipe2"
        #expect(signUp.usernameError == nil)
    }

    @Test func otherFailuresStayUnderThePassword() async throws {
        let stub = StubAccount()
        stub.signUpResult = .failure(.onSave)
        let signUp = try filled(stub)
        await signUp.signUp()
        #expect(
            signUp.credentialsError
                == String(appLocalized: "Couldn't create the account. Try again."))
        #expect(signUp.usernameError == nil)
        #expect(!String(signUp.credentialsFooter.characters).isEmpty)
    }
}
