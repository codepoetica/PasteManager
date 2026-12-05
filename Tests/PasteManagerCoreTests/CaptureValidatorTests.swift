import Foundation
import XCTest
@testable import PasteManagerCore

final class CaptureValidatorTests: XCTestCase {
    func testSensitiveContentIsRejected() {
        let raw = RawClipboardCapture(content: .text(plain: "secret"), hasSensitiveMarker: true)
        XCTAssertThrowsError(try CaptureValidator.validate(raw)) { error in
            XCTAssertEqual(error as? CaptureError, .sensitive)
        }
    }

    func testEmptyAndUnsupportedContentIsRejected() {
        XCTAssertThrowsError(try CaptureValidator.validate(RawClipboardCapture(
            content: .text(plain: ""), hasSensitiveMarker: false
        ))) { XCTAssertEqual($0 as? CaptureError, .empty) }

        XCTAssertThrowsError(try CaptureValidator.validate(RawClipboardCapture(
            content: CapturedContent(kind: .text), hasSensitiveMarker: false
        ))) { XCTAssertEqual($0 as? CaptureError, .unsupported) }
    }

    func testTextAndRTFLimitsAreInclusive() throws {
        let text = String(repeating: "a", count: 10 * 1024 * 1024)
        let rtf = Data(count: 10 * 1024 * 1024)
        XCTAssertNoThrow(try CaptureValidator.validate(RawClipboardCapture(
            content: .text(plain: text, rtf: rtf), hasSensitiveMarker: false
        )))

        XCTAssertThrowsError(try CaptureValidator.validate(RawClipboardCapture(
            content: .text(plain: text + "a"), hasSensitiveMarker: false
        ))) { XCTAssertEqual($0 as? CaptureError, .textTooLarge) }

        XCTAssertThrowsError(try CaptureValidator.validate(RawClipboardCapture(
            content: .text(plain: "ok", rtf: Data(count: 10 * 1024 * 1024 + 1)),
            hasSensitiveMarker: false
        ))) { XCTAssertEqual($0 as? CaptureError, .rtfTooLarge) }
    }

    func testImageLimitIsInclusive() throws {
        let maximum = Data(count: 100 * 1024 * 1024)
        XCTAssertNoThrow(try CaptureValidator.validate(RawClipboardCapture(
            content: .image(data: maximum, fileExtension: "png"), hasSensitiveMarker: false
        )))

        XCTAssertThrowsError(try CaptureValidator.validate(RawClipboardCapture(
            content: .image(data: Data(count: 100 * 1024 * 1024 + 1), fileExtension: "png"),
            hasSensitiveMarker: false
        ))) { XCTAssertEqual($0 as? CaptureError, .imageTooLarge) }
    }

    func testMultiByteTextUsesUTF8ByteCount() {
        let text = String(repeating: "界", count: (10 * 1024 * 1024 / 3) + 1)
        XCTAssertThrowsError(try CaptureValidator.validate(RawClipboardCapture(
            content: .text(plain: text), hasSensitiveMarker: false
        ))) { XCTAssertEqual($0 as? CaptureError, .textTooLarge) }
    }
}
