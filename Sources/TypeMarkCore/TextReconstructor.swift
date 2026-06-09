import Foundation

public struct TextReconstructor: Sendable {
    private var buffer = ""

    public init() {}

    public var currentText: String {
        buffer
    }

    public mutating func apply(_ input: TextInput) {
        switch input {
        case .character(let value):
            buffer.append(value)
        case .backspace:
            if !buffer.isEmpty {
                buffer.removeLast()
            }
        case .enter:
            buffer.append("\n")
        case .tab:
            buffer.append("\t")
        case .space:
            buffer.append(" ")
        case .shortcut, .ignored:
            break
        }
    }

    public mutating func drain() -> String {
        let text = buffer
        buffer.removeAll(keepingCapacity: true)
        return text
    }
}
