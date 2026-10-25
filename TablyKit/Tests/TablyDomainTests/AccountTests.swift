import Foundation
import TablyDomain
import Testing

struct AccountTests {
    private let person = Person(id: "p1", username: "rafaelescaleira")

    @Test func canOnlyWhatItHasTheCapabilityFor() {
        let account = Account(person: person, capabilities: [.post, .comment, .vote])
        #expect(account.can(.post))
        #expect(account.can(.vote))
        #expect(!account.can(.moderate))
        #expect(account.id == "p1")
    }

    @Test func aNukedAccountCanDoNothing() {
        let account = Account(person: person, capabilities: [.post, .comment, .nuked])
        #expect(Capability.allCases.allSatisfy { !account.can($0) })
    }

    @Test func profileChangesKnowWhenTheyAreEmpty() {
        #expect(ProfileChanges().isEmpty)
        #expect(!ProfileChanges(notifications: false).isEmpty)
        #expect(!ProfileChanges(bio: "").isEmpty)
    }
}
