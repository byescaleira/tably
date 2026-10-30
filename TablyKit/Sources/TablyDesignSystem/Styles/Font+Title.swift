import SwiftUI

extension Font.TextStyle {
    public var isTitle: Bool {
        switch self {
        case .largeTitle, .title, .title2, .title3: true
        default: false
        }
    }
}
