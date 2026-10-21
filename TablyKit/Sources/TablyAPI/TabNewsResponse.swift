import Foundation

public struct TabNewsResponse<Value: Sendable>: Sendable {
    public let value: Value
    public let status: Int
    public let page: PageInfo?
    public let session: SessionCookie?

    public init(value: Value, status: Int, page: PageInfo?, session: SessionCookie?) {
        self.value = value
        self.status = status
        self.page = page
        self.session = session
    }
}
