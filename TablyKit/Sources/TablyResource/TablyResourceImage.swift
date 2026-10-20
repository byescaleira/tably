import SwiftUI

public enum TablyResourceImage {
    public static func appIcon(_ name: String) -> Image {
        Image(name, bundle: .module)
    }
}
