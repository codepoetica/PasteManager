open class XCTestCase {
    public init() {}
}

public enum XCTestObservation {
    public private(set) static var failures: [String] = []

    public static func reset() {
        failures = []
    }

    public static func record(_ message: String, file: StaticString, line: UInt) {
        failures.append("\(file):\(line): \(message)")
    }
}

public func XCTFail(_ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    XCTestObservation.record(message.isEmpty ? "failed" : message, file: file, line: line)
}

public func XCTAssertTrue(_ expression: @autoclosure () throws -> Bool, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        if try !expression() { XCTestObservation.record(message.isEmpty ? "expected true" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertFalse(_ expression: @autoclosure () throws -> Bool, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        if try expression() { XCTestObservation.record(message.isEmpty ? "expected false" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertEqual<T: Equatable>(_ lhs: @autoclosure () throws -> T, _ rhs: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        let left = try lhs()
        let right = try rhs()
        if left != right {
            let detail = "expected \(right), got \(left)"
            XCTestObservation.record(message.isEmpty ? detail : "\(message): \(detail)", file: file, line: line)
        }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertNotEqual<T: Equatable>(_ lhs: @autoclosure () throws -> T, _ rhs: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        let left = try lhs()
        let right = try rhs()
        if left == right { XCTestObservation.record(message.isEmpty ? "values were equal" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertNil(_ expression: @autoclosure () throws -> Any?, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        if try expression() != nil { XCTestObservation.record(message.isEmpty ? "expected nil" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertNotNil(_ expression: @autoclosure () throws -> Any?, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        if try expression() == nil { XCTestObservation.record(message.isEmpty ? "expected non-nil" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertThrowsError<T>(_ expression: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line, _ errorHandler: (Error) -> Void = { _ in }) {
    do {
        _ = try expression()
        XCTestObservation.record(message.isEmpty ? "expected an error" : message, file: file, line: line)
    } catch {
        errorHandler(error)
    }
}

public func XCTAssertNoThrow<T>(_ expression: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do { _ = try expression() }
    catch { XCTestObservation.record(message.isEmpty ? "unexpected error \(error)" : message, file: file, line: line) }
}

public func XCTAssertGreaterThan<T: Comparable>(_ lhs: @autoclosure () throws -> T, _ rhs: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        if try lhs() <= rhs() { XCTestObservation.record(message.isEmpty ? "expected greater value" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public func XCTAssertLessThan<T: Comparable>(_ lhs: @autoclosure () throws -> T, _ rhs: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    do {
        if try lhs() >= rhs() { XCTestObservation.record(message.isEmpty ? "expected lesser value" : message, file: file, line: line) }
    } catch { XCTestObservation.record("threw \(error)", file: file, line: line) }
}

public enum XCTUnwrapError: Error {
    case unexpectedNil
}

public func XCTUnwrap<T>(_ expression: @autoclosure () throws -> T?, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) throws -> T {
    let value = try expression()
    guard let value else {
        XCTestObservation.record(message.isEmpty ? "expected non-nil" : message, file: file, line: line)
        throw XCTUnwrapError.unexpectedNil
    }
    return value
}
