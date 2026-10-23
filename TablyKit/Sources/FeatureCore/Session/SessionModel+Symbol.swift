import Foundation

public enum InitialSymbol {
    public static func of(_ username: String?, fallback: String) -> String {
        guard let initial = username?.lowercased().first, initial.isASCII,
            initial.isLetter || initial.isNumber
        else { return fallback }
        return "\(initial).circle.fill"
    }
}

extension SessionModel {
    public var accountSymbol: String {
        InitialSymbol.of(account?.person.username, fallback: AppSection.account.systemImage)
    }
}
