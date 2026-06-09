import Testing
@testable import TypeMarkCore

struct TextInputTests {
    @Test func diagnosticKindDoesNotExposeCharacterContent() {
        #expect(TextInput.character("secret").diagnosticKind == "character")
        #expect(TextInput.shortcut(key: "c").diagnosticKind == "shortcut")
        #expect(TextInput.backspace.diagnosticKind == "backspace")
        #expect(TextInput.enter.diagnosticKind == "enter")
        #expect(TextInput.tab.diagnosticKind == "tab")
        #expect(TextInput.space.diagnosticKind == "space")
        #expect(TextInput.ignored.diagnosticKind == "ignored")
    }
}
