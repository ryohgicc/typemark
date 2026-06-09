import Foundation

public enum TextInput: Equatable, Sendable {
    case character(String)
    case backspace
    case enter
    case tab
    case space
    case shortcut(key: String)
    case ignored
}

public extension TextInput {
    var diagnosticKind: String {
        switch self {
        case .character:
            return "character"
        case .backspace:
            return "backspace"
        case .enter:
            return "enter"
        case .tab:
            return "tab"
        case .space:
            return "space"
        case .shortcut:
            return "shortcut"
        case .ignored:
            return "ignored"
        }
    }
}
