import Foundation
import TablyAPI
import TablyDomain

struct TabNewsPersonRepository: PersonRepository {
    let gateway: TabNewsGateway

    func person(username: String) async throws -> Person {
        let payload = try await gateway.read(TabNewsRoutes.user(username: username)).value
        guard let person = TabNewsConversion.person(payload) else { throw TablyError.missingRecord }
        return person
    }
}
