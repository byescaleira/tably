import Foundation
import TablyDomain

/// App-level environment loader. The app reads the `TABNEWS_*` keys from
/// `Info.plist` (fed by the active `.xcconfig` scheme) and constructs a
/// `TablyEnvironment`, which it injects into the networking layer. Networking
/// never reads `Bundle.main` itself — this keeps the stack testable and makes
/// the environment an explicit, injected dependency.
extension TablyEnvironment {
    /// Builds the environment from the app's `Info.plist`, falling back to
    /// `.production` when the keys are missing or malformed (e.g. running
    /// outside the configured scheme).
    public static func fromInfoPlist(bundle: Bundle = .main) -> TablyEnvironment {
        func string(_ key: String) -> String? {
            (bundle.object(forInfoDictionaryKey: key) as? String)?.trimmingCharacters(in: .whitespaces)
        }
        guard let apiString = string("TABNEWS_API_BASE"),
              let apiBase = URL(string: apiString),
              let webString = string("TABNEWS_WEB_BASE"),
              let webBase = URL(string: webString)
        else {
            return .production
        }
        let name = string("TABNEWS_ENV_NAME") ?? "production"
        return TablyEnvironment(name: name, apiBase: apiBase, webBase: webBase)
    }
}