import Foundation
import SwiftData
import Nebula
import TablyDomain

/// Factory for the app's `ModelContainer`, registering the two SwiftData models
/// that back the offline cache (``CachedContent``, ``CachedUser``). The app
/// creates a single container at the composition root and injects it into the
/// cache store(s); features never touch SwiftData directly.
public enum TablyModelContainer {
    /// The schema shared by every Tably `ModelContainer`.
    public static var schema: Schema {
        Schema([CachedContent.self, CachedUser.self])
    }

    /// Creates a `ModelContainer` for the Tably cache models.
    ///
    /// - Parameter inMemory: when `true`, the container is stored in memory only
    ///   (use in tests and previews). Defaults to `false` (on-disk store).
    /// - Returns: a configured `ModelContainer`, or a `NebulaError` wrapping the
    ///   SwiftData failure (e.g. a schema mismatch after a model change).
    public static func make(inMemory: Bool = false) throws(NebulaError) -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            throw TablyInfraError.wrap(
                error,
                domain: TablyInfraErrorDomain.storage,
                kind: .unknown,
                message: "Falha ao criar o container SwiftData do tably."
            )
        }
    }
}