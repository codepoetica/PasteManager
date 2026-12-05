import XCTest
@testable import PasteManagerCore

final class TextNormalizerTests: XCTestCase {
    func testIdentityNormalizesNewlinesAndUnicodeOnly() {
        let input = "  e\u{301}\r\nA\t\rB  "
        XCTAssertEqual(TextNormalizer.identity(input), "  \u{E9}\nA\t\nB  ")
    }

    func testIdentityRemainsCaseSensitive() {
        XCTAssertNotEqual(TextNormalizer.identity("Copy"), TextNormalizer.identity("copy"))
    }

    func testFoldForSearchIgnoresCaseWithoutFoldingDiacritics() {
        XCTAssertEqual(TextNormalizer.foldForSearch("AbC"), "abc")
        XCTAssertNotEqual(TextNormalizer.foldForSearch("\u{E9}"), TextNormalizer.foldForSearch("e"))
    }

    func testIdentityNormalizationDoesNotChangePersistedText() throws {
        let original = "  Command\r\n  --flag  "
        let raw = RawClipboardCapture(content: .text(plain: original), hasSensitiveMarker: false)

        let validated = try CaptureValidator.validate(raw)

        XCTAssertEqual(validated.plainText, original)
        XCTAssertEqual(TextNormalizer.identity(original), "  Command\n  --flag  ")
    }
}
