import Foundation
import Testing

@testable import FeatureCore

@MainActor
struct ParticipationTermsTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard

    @Test func anActionWaitsForTheTermsAndRunsAfterAgreeing() {
        let terms = ParticipationTerms(defaults: defaults)
        var ran = 0
        terms.perform { ran += 1 }
        #expect(ran == 0)
        #expect(terms.isAsking)
        terms.accept()
        #expect(!terms.isAsking)
        terms.finish()
        #expect(ran == 1)
        terms.perform { ran += 1 }
        #expect(ran == 2)
        #expect(ParticipationTerms(defaults: defaults).isAccepted)
    }

    @Test func cancellingDropsTheAction() {
        let terms = ParticipationTerms(defaults: defaults)
        var ran = false
        terms.perform { ran = true }
        terms.decline()
        terms.finish()
        #expect(!ran)
        #expect(!terms.isAccepted)
    }

    @Test func aLateDismissKeepsANewerRequest() {
        let terms = ParticipationTerms(defaults: defaults)
        var ran = ""
        terms.perform { ran = "first" }
        terms.decline()
        terms.finish()
        terms.perform { ran = "second" }
        terms.finish()
        #expect(terms.isAsking)
        terms.accept()
        terms.finish()
        #expect(ran == "second")
    }
}
