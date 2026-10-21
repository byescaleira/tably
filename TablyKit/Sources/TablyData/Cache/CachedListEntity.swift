import Foundation
import SwiftData

@Model
final class CachedListEntity {
    #Index<CachedListEntity>([\.key], [\.kind, \.cachedAt])
    var key: String = ""
    var kind: String = ""
    var payload: Data = Data()
    var cachedAt: Date = Date.distantPast

    init(key: String, kind: String, payload: Data, cachedAt: Date) {
        self.key = key
        self.kind = kind
        self.payload = payload
        self.cachedAt = cachedAt
    }
}
