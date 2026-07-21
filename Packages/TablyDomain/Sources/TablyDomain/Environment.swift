import Foundation

/// A TabNews API environment. The app selects one at composition-root time
/// (from `Info.plist` keys fed by the active `.xcconfig`) and injects it into
/// the networking layer. Networking never reads `Bundle.main` itself.
public struct TablyEnvironment: Sendable, Hashable {
    public let name: String
    public let apiBase: URL
    public let webBase: URL

    public init(name: String, apiBase: URL, webBase: URL) {
        self.name = name
        self.apiBase = apiBase
        self.webBase = webBase
    }

    /// Production TabNews (HTTPS-only, default ATS).
    public static let production = TablyEnvironment(
        name: "production",
        apiBase: URL(string: "https://www.tabnews.com.br/api/v1")!,
        webBase: URL(string: "https://www.tabnews.com.br")!
    )

    /// Local Docker dev stack (`npm run dev` on :3000; ATS localhost exception).
    public static let local = TablyEnvironment(
        name: "local",
        apiBase: URL(string: "http://localhost:3000/api/v1")!,
        webBase: URL(string: "http://localhost:3000")!
    )
}