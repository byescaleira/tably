import Foundation
import TablyResource
import Testing

struct AnimationResourceTests {
    @Test(arguments: [
        "block", "done", "editor", "launch", "offline", "privacy", "tabcash", "tabcoins", "trouble",
    ])
    func embedsAPlayableAnimation(name: String) throws {
        let json = try #require(TablyResourceAnimation.json(named: name))
        let object = try #require(
            try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        #expect(object["w"] as? Int == 320)
        #expect(object["h"] as? Int == 180)
        #expect(object["fr"] as? Int == 60)
    }

    @Test func returnsNothingForUnknownNames() {
        #expect(TablyResourceAnimation.json(named: "missing") == nil)
    }
}
