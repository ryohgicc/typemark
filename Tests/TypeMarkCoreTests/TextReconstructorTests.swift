import Testing
@testable import TypeMarkCore

struct TextReconstructorTests {
    @Test func typingBackspaceAndPunctuationReconstructsCurrentText() {
        var reconstructor = TextReconstructor()

        for input in ["h", "e", "l", "l", "o"] {
            reconstructor.apply(.character(input))
        }
        reconstructor.apply(.backspace)
        reconstructor.apply(.character("!"))

        #expect(reconstructor.currentText == "hell!")
    }

    @Test func shortcutKeysAreIgnored() {
        var reconstructor = TextReconstructor()

        reconstructor.apply(.character("a"))
        reconstructor.apply(.shortcut(key: "c"))
        reconstructor.apply(.character("b"))

        #expect(reconstructor.currentText == "ab")
    }

    @Test func whitespaceInputsAreReconstructed() {
        var reconstructor = TextReconstructor()

        reconstructor.apply(.character("hello"))
        reconstructor.apply(.space)
        reconstructor.apply(.character("world"))
        reconstructor.apply(.enter)
        reconstructor.apply(.tab)
        reconstructor.apply(.character("done"))

        #expect(reconstructor.currentText == "hello world\n\tdone")
    }
}
