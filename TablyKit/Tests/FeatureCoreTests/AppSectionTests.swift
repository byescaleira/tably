import Foundation
import TablyData
import TablyDomain
import Testing

@testable import FeatureCore

struct NamedAccount: AccountRepository {
    let username: String

    func sessionStates() async -> AsyncStream<SessionState> {
        AsyncStream { $0.yield(.signedIn) }
    }

    func currentAccount() async throws -> Account? {
        Account(person: Person(id: "1", username: username))
    }

    func signIn(email: String, password: String) async throws -> Account {
        throw TablyError.onSave
    }

    func signOut() async throws {}

    func activate(token: String) async throws {}

    func confirmEmail(token: String) async throws {}

    func requestPasswordReset(email: String) async throws {}

    func resetPassword(token: String, password: String) async throws {}

    func updateProfile(_ changes: ProfileChanges) async throws -> Account {
        throw TablyError.onSave
    }
}

@MainActor
struct AppSectionTests {
    @Test func searchClosesTheTabsAsTheProminentTab() {
        #expect(AppSection.tabs == [.home, .feed, .library, .settings, .search])
        if #available(iOS 27, macOS 27, tvOS 27, visionOS 27, *) {
            #expect(AppSection.search.role == .prominent)
        } else {
            #expect(AppSection.search.role == .search)
        }
        #expect(AppSection.settings.role == nil)
        #expect(AppSection.settings.systemImage == "gearshape")
    }

    @Test func readingPlaceholderPerSection() {
        for section in [AppSection.home, .feed, .library] {
            #expect(section.readingPlaceholderTitle == String(appLocalized: "Choose a Post"))
            #expect(
                section.readingPlaceholderMessage
                    == String(appLocalized: "Posts you pick in the list open here."))
            #expect(section.readingPlaceholderAnimation == .posts)
        }
        #expect(AppSection.search.readingPlaceholderTitle == String(appLocalized: "Choose a Topic"))
        #expect(
            AppSection.search.readingPlaceholderMessage
                == String(appLocalized: "Topics you pick open here."))
        #expect(AppSection.search.readingPlaceholderAnimation == .search)
        #expect(
            AppSection.settings.readingPlaceholderTitle == String(appLocalized: "Choose a Setting"))
        #expect(
            AppSection.settings.readingPlaceholderMessage
                == String(appLocalized: "The page you pick in Settings opens here."))
    }

    @Test(arguments: [("filipe", "f.circle.fill"), ("9lives", "9.circle.fill")])
    func theAccountTabShowsTheInitial(username: String, symbol: String) async throws {
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.account = NamedAccount(username: username)
        let session = SessionModel(repositories: repositories)
        #expect(session.accountSymbol == "person.crop.circle")
        await session.apply(.signedIn)
        #expect(session.accountSymbol == symbol)
    }
}
