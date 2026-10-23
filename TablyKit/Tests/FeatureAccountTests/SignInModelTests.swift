import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureAccount

@MainActor
struct SignInModelTests {
    private func model(_ stub: StubAccount) throws -> SignInModel {
        SignInModel(repositories: try stub.repositories())
    }

    @Test func waitsForAValidEmailAndPassword() async throws {
        let stub = StubAccount()
        let signIn = try model(stub)
        #expect(!signIn.canSubmit)
        signIn.email = "filipe"
        signIn.password = "12345678"
        #expect(!signIn.canSubmit)
        signIn.email = "filipe@tabnews.com.br"
        signIn.password = "1234567"
        #expect(!signIn.canSubmit)
        signIn.password = "12345678"
        #expect(signIn.canSubmit)
        await signIn.signIn()
        #expect(stub.signInCalls.count == 1)
    }

    @Test func signsInWithTheTrimmedEmail() async throws {
        let stub = StubAccount()
        stub.signInResult = .success(StubAccount.account())
        let signIn = try model(stub)
        signIn.email = "  filipe@tabnews.com.br "
        signIn.password = "12345678"
        await signIn.signIn()
        #expect(signIn.isSignedIn)
        #expect(stub.signInCalls.first?.email == "filipe@tabnews.com.br")
        #expect(signIn.errorMessage == nil)
    }

    @Test func aWrongPasswordStaysTypedAndClearsWhenEdited() async throws {
        let stub = StubAccount()
        let signIn = try model(stub)
        signIn.email = "filipe@tabnews.com.br"
        signIn.password = "12345678"
        await signIn.signIn()
        #expect(!signIn.isSignedIn)
        #expect(signIn.errorMessage == TablyError.invalidCredentials.errorDescription)
        #expect(signIn.email == "filipe@tabnews.com.br")
        #expect(signIn.password == "12345678")
        signIn.password = "123456789"
        #expect(signIn.errorMessage == nil)
    }

    @Test func anInactiveAccountSaysANewLinkWasSent() async throws {
        let stub = StubAccount()
        stub.signInResult = .failure(.accountNotActivated)
        let signIn = try model(stub)
        signIn.email = "filipe@tabnews.com.br"
        signIn.password = "12345678"
        await signIn.signIn()
        #expect(signIn.isAwaitingActivation)
        #expect(signIn.errorMessage?.isEmpty == false)
        #expect(signIn.errorMessage != TablyError.accountNotActivated.errorDescription)
    }

    @Test func aGenericFailureSaysItCouldNotSignIn() async throws {
        let stub = StubAccount()
        stub.signInResult = .failure(.onSave)
        let signIn = try model(stub)
        signIn.email = "filipe@tabnews.com.br"
        signIn.password = "12345678"
        await signIn.signIn()
        #expect(signIn.errorMessage == String(appLocalized: "Couldn't sign in. Try again."))
        #expect(signIn.field(after: .email) == .password)
        #expect(signIn.field(after: .password) == nil)
    }
}
