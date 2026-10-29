import Testing

@testable import FeatureCore

#if canImport(UIKit)
    import UIKit
#elseif canImport(AppKit)
    import AppKit
#endif

struct TopicSymbolTests {
    @Test(arguments: [
        ("ia", "sparkles"),
        ("machinelearning", "brain"),
        ("google", "building.2"),
        ("apple", "apple.logo"),
        ("github", "arrow.triangle.branch"),
        ("swift", "swift"),
        ("python", "chevron.left.forwardslash.chevron.right"),
        ("opensource", "chevron.left.forwardslash.chevron.right"),
        ("web", "globe"),
        ("bancodedados", "cylinder.split.1x2"),
        ("seguranca", "lock.shield"),
        ("aws", "cloud"),
        ("docker", "shippingbox"),
        ("servidor", "server.rack"),
        ("linux", "terminal"),
        ("android", "iphone"),
    ])
    func mapsEachCategory(key: String, symbol: String) {
        #expect(TopicSymbol.symbol(for: key) == symbol)
    }

    @Test(arguments: ["Segurança", "Next.js", "Banco de Dados", "Open-AI", "C#"])
    func normalizesTheKeyBeforeLookingUp(key: String) {
        #expect(TopicSymbol.symbol(for: key) != nil)
    }

    @Test(arguments: ["carreira", "meta", "app", "pix", ""])
    func leavesUnknownAndAmbiguousTopicsWithoutSymbol(key: String) {
        #expect(TopicSymbol.symbol(for: key) == nil)
    }

    @Test func listsEachKeyOnceAndAlreadyNormalized() {
        let keys = TopicSymbol.categories.flatMap(\.keys)
        #expect(Set(keys).count == keys.count)
        #expect(keys.allSatisfy { TopicSymbol.normalized($0) == $0 })
    }

    @Test func usesOnlySymbolsTheSystemHas() {
        for symbol in Set(TopicSymbol.categories.map(\.symbol)) {
            #if canImport(UIKit)
                #expect(UIImage(systemName: symbol) != nil, "\(symbol)")
            #elseif canImport(AppKit)
                #expect(
                    NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil,
                    "\(symbol)")
            #endif
        }
    }
}
