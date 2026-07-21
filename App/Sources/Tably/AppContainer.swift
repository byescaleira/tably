import Foundation
import Observation
import SwiftData
import Nebula
import TablyDomain
import TablyNetworking
import TablyInfra
import FeatureAuth
import FeatureFeed
import FeatureContent
import FeatureProfile
import FeatureSettings

/// The composition root. A `@MainActor @Observable` container that wires every
/// concrete Nebula-backed implementation to the feature protocols exactly once,
/// at launch. This is the **only** place that knows about `TablyNetworking` /
/// `TablyInfra` together with the features — the dependency-direction seam
/// (`App → Features → Domain ← Networking/Infra`) lives here.
///
/// Features receive only `TablyDomain` protocols; none of them name Nebula,
/// URLSession, or the networking/infra packages. Swapping the engine (e.g. for
/// a mock backend in tests) means replacing what this file constructs.
@MainActor
@Observable
public final class AppContainer {
    // MARK: Environment
    public let environment: TablyEnvironment

    // MARK: Infrastructure (retained for the app's lifetime)
    public let sessionStore: KeychainSessionTokenStore
    public let modelContainer: ModelContainer
    /// Offline content cache. Service-layer integration (consulting this as a
    /// fallback before hitting the network) is a follow-up; the store is built
    /// and retained now so the SwiftData stack is warm at launch.
    public let contentCache: SwiftDataContentCache

    // MARK: Features
    public let feed: FeedFeature
    public let auth: AuthFeature
    public let content: ContentFeature
    public let profile: ProfileFeature
    public let settings: SettingsFeature

    /// Creates the container for a given environment, building the full stack.
    public init(environment: TablyEnvironment) throws(NebulaError) {
        self.environment = environment

        // Infra: Keychain session token store + SwiftData content cache.
        let sessionStore = KeychainSessionTokenStore()
        let modelContainer = try TablyModelContainer.make(inMemory: false)
        let contentCache = SwiftDataContentCache(container: modelContainer)
        self.sessionStore = sessionStore
        self.modelContainer = modelContainer
        self.contentCache = contentCache

        // Networking: Nebula-backed transport + cookie session interceptor.
        let stack = TablyNetworkingStack(environment: environment, sessionStore: sessionStore)
        let client = stack.client

        // Concrete domain-service implementations, all sharing one client.
        let contents = TabNewsContentService(client: client)
        let users = TabNewsUserService(client: client)
        let tree = TabNewsContentTreeService(client: client)
        let tabcoins = TabNewsTabCoinService(client: client)
        let authSvc = TabNewsAuthService(client: client, sessionStore: sessionStore)

        // Features — each gets only the protocols it needs.
        self.feed = FeedFeature(contents: contents)
        self.auth = AuthFeature(auth: authSvc, users: users)
        self.content = ContentFeature(contents: contents, tree: tree, tabcoins: tabcoins)
        self.profile = ProfileFeature(users: users)
        self.settings = SettingsFeature(auth: authSvc, users: users, environment: environment)
    }

    /// Convenience: builds the container from the app's `Info.plist` environment.
    public static func fromInfoPlist(bundle: Bundle = .main) throws(NebulaError) -> AppContainer {
        try AppContainer(environment: .fromInfoPlist(bundle: bundle))
    }
}