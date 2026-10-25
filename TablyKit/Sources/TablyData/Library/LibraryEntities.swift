import Foundation
import SwiftData

@Model
final class ReadEntity {
    var key: String = ""
    var payload: Data = Data()
    var openedAt: Date = Date.distantPast
    var progress: Double = 0

    init(key: String, payload: Data, openedAt: Date, progress: Double) {
        self.key = key
        self.payload = payload
        self.openedAt = openedAt
        self.progress = progress
    }
}

@Model
final class LikeEntity {
    var key: String = ""
    var payload: Data = Data()
    var likedAt: Date = Date.distantPast

    init(key: String, payload: Data, likedAt: Date) {
        self.key = key
        self.payload = payload
        self.likedAt = likedAt
    }
}

@Model
final class VoteEntity {
    var key: String = ""
    var owner: String = ""
    var direction: String = ""
    var payload: Data = Data()
    var votedAt: Date = Date.distantPast

    init(key: String, owner: String, direction: String, payload: Data, votedAt: Date) {
        self.key = key
        self.owner = owner
        self.direction = direction
        self.payload = payload
        self.votedAt = votedAt
    }
}

@Model
final class BalanceEntity {
    var owner: String = ""
    var day: Date = Date.distantPast
    var tabcoins: Int = 0
    var tabcash: Int = 0

    init(owner: String, day: Date, tabcoins: Int, tabcash: Int) {
        self.owner = owner
        self.day = day
        self.tabcoins = tabcoins
        self.tabcash = tabcash
    }
}

@Model
final class VoiceEntity {
    var id: String = ""
    var name: String = ""
    var created: Date = Date.distantPast
    @Attribute(.externalStorage) var reference: Data = Data()
    var removed: Bool = false

    init(id: String, name: String, created: Date, reference: Data) {
        self.id = id
        self.name = name
        self.created = created
        self.reference = reference
    }
}

@Model
final class HiddenEntity {
    var key: String = ""
    var payload: Data = Data()
    var hiddenAt: Date = Date.distantPast

    init(key: String, payload: Data, hiddenAt: Date) {
        self.key = key
        self.payload = payload
        self.hiddenAt = hiddenAt
    }
}

@Model
final class BlockEntity {
    var username: String = ""
    var blockedAt: Date = Date.distantPast

    init(username: String, blockedAt: Date) {
        self.username = username
        self.blockedAt = blockedAt
    }
}

@Model
final class SourceEntity {
    var key: String = ""
    var payload: Data = Data()
    var addedAt: Date = Date.distantPast

    init(key: String, payload: Data, addedAt: Date) {
        self.key = key
        self.payload = payload
        self.addedAt = addedAt
    }
}

@Model
final class SavedEntity {
    var key: String = ""
    var payload: Data = Data()
    var savedAt: Date = Date.distantPast

    init(key: String, payload: Data, savedAt: Date) {
        self.key = key
        self.payload = payload
        self.savedAt = savedAt
    }
}

@Model
final class MutedEntity {
    var key: String = ""
    var term: String = ""
    var addedAt: Date = Date.distantPast

    init(key: String, term: String, addedAt: Date) {
        self.key = key
        self.term = term
        self.addedAt = addedAt
    }
}
