import Foundation
import Testing

@testable import FeatureAccount

@MainActor
struct SignUpModelTests {
    @Test func opensTheSignUpPageOfTheTabNewsWebsite() throws {
        let signUp = SignUpModel()
        let url = try #require(signUp.signUpURL)
        #expect(signUp.canOpenSignUp)
        #expect(url.scheme == "https")
        #expect(url.host() == "www.tabnews.com.br")
        #expect(url.path() == "/cadastro")
    }

    @Test func explainsEveryStepAndLinksTheTermsOfUse() {
        let signUp = SignUpModel()
        let texts = [
            signUp.title, signUp.message, signUp.websiteStepTitle, signUp.websiteStepDetail,
            signUp.emailStepTitle, signUp.emailStepDetail, signUp.signInStepTitle,
            signUp.signInStepDetail, signUp.openTitle, signUp.openHint, signUp.signInTitle,
            signUp.termsNotice, signUp.termsTitle,
        ]
        #expect(texts.allSatisfy { !$0.isEmpty })
        #expect(Set(texts).count == texts.count)
        #expect(signUp.termsURL == URL(string: "https://www.tabnews.com.br/termos-de-uso"))
    }
}
