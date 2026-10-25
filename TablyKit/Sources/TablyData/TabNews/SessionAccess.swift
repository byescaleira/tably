import Foundation
import TablyAPI

protocol SessionAccess: Sendable {
    func token() async -> String?
    func apply(_ cookie: SessionCookie) async
    func expire(token: String?) async
}
