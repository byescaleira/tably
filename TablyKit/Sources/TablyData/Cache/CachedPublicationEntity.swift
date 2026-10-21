import Foundation
import SwiftData

@Model
final class CachedPublicationEntity {
    #Index<CachedPublicationEntity>([\.key], [\.cachedAt])
    var key: String = ""
    var payload: Data = Data()
    var cachedAt: Date = Date.distantPast

    init(key: String, payload: Data, cachedAt: Date) {
        self.key = key
        self.payload = payload
        self.cachedAt = cachedAt
    }
}
