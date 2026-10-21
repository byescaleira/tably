import Testing

@testable import TablyDomain

struct AccountRulesTests {
    @Test(arguments: [
        ("filipe@tabnews.com.br", true), (" ana@site.io ", true), ("a@b.co", false),
        ("filipe", false), ("filipe@", false), ("@tabnews.com.br", false),
        ("fi lipe@tabnews.com.br", false), ("filipe@tabnews", false), ("filipe@.com", false),
    ])
    func recognizesAnEmail(text: String, isEmail: Bool) {
        #expect(AccountRules.isEmail(text) == isEmail)
    }

    @Test func acceptsPasswordsFromEightToSeventyTwo() {
        #expect(!AccountRules.isPassword("1234567"))
        #expect(AccountRules.isPassword("12345678"))
        #expect(AccountRules.isPassword(String(repeating: "a", count: 72)))
        #expect(!AccountRules.isPassword(String(repeating: "a", count: 73)))
        #expect(!AccountRules.isPassword("  1234567  "))
    }
}
