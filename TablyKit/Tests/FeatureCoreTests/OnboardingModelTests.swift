import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct OnboardingModelTests {
    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "onboarding-\(UUID().uuidString)"))
    }

    @Test func opensOnceAfterTheSplash() throws {
        let defaults = try freshDefaults()
        let onboarding = OnboardingModel(defaults: defaults)
        onboarding.offer(isLaunchDismissed: false)
        #expect(!onboarding.isPresented)
        onboarding.offer(isLaunchDismissed: true)
        #expect(onboarding.isPresented)
        onboarding.finish(signIn: false)
        #expect(!onboarding.isPresented)
        let next = OnboardingModel(defaults: defaults)
        next.offer(isLaunchDismissed: true)
        #expect(!next.isPresented)
    }

    @Test func walksTheStepsAndBack() throws {
        let onboarding = OnboardingModel(defaults: try freshDefaults())
        onboarding.show()
        #expect(!onboarding.canGoBack)
        onboarding.back()
        #expect(onboarding.step == .welcome)
        onboarding.advance()
        onboarding.advance()
        #expect(onboarding.step == .tabcash)
        #expect(onboarding.canGoBack)
        onboarding.back()
        #expect(onboarding.step == .tabcoins)
        onboarding.primary()
        onboarding.primary()
        onboarding.primary()
        #expect(onboarding.step == .ready)
        #expect(onboarding.isLast)
        #expect(onboarding.primaryTitle == String(appLocalized: "Start Reading"))
        onboarding.primary()
        #expect(!onboarding.isPresented)
        #expect(onboarding.isDone)
        #expect(!onboarding.takeSignInRequest())
    }

    @Test func theTVPromisesOnlyReading() throws {
        let onboarding = OnboardingModel(defaults: try freshDefaults())
        let tv = onboarding.readyMessage(isSignedIn: false, canSignIn: false)
        #expect(tv != onboarding.readyMessage(isSignedIn: false, canSignIn: true))
        #expect(tv != onboarding.readyMessage(isSignedIn: true, canSignIn: false))
    }

    @Test func signInIsOfferedOnlyAtTheEndWithoutAnAccount() throws {
        let onboarding = OnboardingModel(defaults: try freshDefaults())
        onboarding.show()
        #expect(onboarding.secondaryTitle(isSignedIn: false, canSignIn: true) == nil)
        for _ in 0..<3 { onboarding.advance() }
        #expect(onboarding.secondaryTitle(isSignedIn: false, canSignIn: true) != nil)
        #expect(onboarding.secondaryTitle(isSignedIn: true, canSignIn: true) == nil)
        #expect(onboarding.secondaryTitle(isSignedIn: false, canSignIn: false) == nil)
        #expect(onboarding.message(isSignedIn: true) != onboarding.message(isSignedIn: false))
        onboarding.finish(signIn: true)
        #expect(onboarding.takeSignInRequest())
        #expect(!onboarding.takeSignInRequest())
    }

    @Test func showingAgainStartsFromTheWelcome() throws {
        let onboarding = OnboardingModel(defaults: try freshDefaults())
        onboarding.show()
        onboarding.advance()
        onboarding.finish(signIn: true)
        onboarding.show()
        #expect(onboarding.step == .welcome)
        #expect(onboarding.isPresented)
        #expect(!onboarding.takeSignInRequest())
    }
}
