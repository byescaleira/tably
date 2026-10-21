import Foundation

public struct Account: Identifiable, Hashable, Sendable {
    public var person: Person
    public var email: String?
    public var notifications: Bool
    public var capabilities: Set<Capability>

    public init(person: Person, capabilities: Set<Capability> = []) {
        self.person = person
        self.capabilities = capabilities
        notifications = true
    }

    public var id: String { person.id }

    public func can(_ capability: Capability) -> Bool {
        !capabilities.contains(.nuked) && capabilities.contains(capability)
    }
}
