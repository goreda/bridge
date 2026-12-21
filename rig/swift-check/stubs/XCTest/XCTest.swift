// XCTest: the assertions and the test-case shape the tree uses, declared with
// their real signatures. Nothing here runs; a test built against this file is
// proved to typecheck, never to pass.
//
// Signatures follow XCTest's public interface: the value arguments are
// @autoclosure and rethrowing, so a call site that compiles against XCTest
// compiles against this.

import Foundation

public func XCTFail(_ message: String = "", file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertTrue(_ expression: @autoclosure () throws -> Bool,
                          _ message: @autoclosure () -> String = "",
                          file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertFalse(_ expression: @autoclosure () throws -> Bool,
                           _ message: @autoclosure () -> String = "",
                           file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertNil(_ expression: @autoclosure () throws -> Any?,
                         _ message: @autoclosure () -> String = "",
                         file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertNotNil(_ expression: @autoclosure () throws -> Any?,
                            _ message: @autoclosure () -> String = "",
                            file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertEqual<T: Equatable>(_ expression1: @autoclosure () throws -> T,
                                         _ expression2: @autoclosure () throws -> T,
                                         _ message: @autoclosure () -> String = "",
                                         file: StaticString = #filePath, line: UInt = #line) {}

// accuracy overloads: Apple's XCTest declares them for FloatingPoint and for Numeric (swift-corelibs-xctest,
// XCTAssert.swift). Without them every XCTAssertEqual(_:_:accuracy:) in the tree failed on the label.
public func XCTAssertEqual<T: FloatingPoint>(_ expression1: @autoclosure () throws -> T,
                                             _ expression2: @autoclosure () throws -> T,
                                             accuracy: T,
                                             _ message: @autoclosure () -> String = "",
                                             file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertEqual<T: Numeric>(_ expression1: @autoclosure () throws -> T,
                                       _ expression2: @autoclosure () throws -> T,
                                       accuracy: T,
                                       _ message: @autoclosure () -> String = "",
                                       file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertNotEqual<T: Equatable>(_ expression1: @autoclosure () throws -> T,
                                            _ expression2: @autoclosure () throws -> T,
                                            _ message: @autoclosure () -> String = "",
                                            file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertGreaterThan<T: Comparable>(_ expression1: @autoclosure () throws -> T,
                                                _ expression2: @autoclosure () throws -> T,
                                                _ message: @autoclosure () -> String = "",
                                                file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertGreaterThanOrEqual<T: Comparable>(_ expression1: @autoclosure () throws -> T,
                                                       _ expression2: @autoclosure () throws -> T,
                                                       _ message: @autoclosure () -> String = "",
                                                       file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertLessThan<T: Comparable>(_ expression1: @autoclosure () throws -> T,
                                             _ expression2: @autoclosure () throws -> T,
                                             _ message: @autoclosure () -> String = "",
                                             file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertLessThanOrEqual<T: Comparable>(_ expression1: @autoclosure () throws -> T,
                                                    _ expression2: @autoclosure () throws -> T,
                                                    _ message: @autoclosure () -> String = "",
                                                    file: StaticString = #filePath, line: UInt = #line) {}

public func XCTAssertThrowsError<T>(_ expression: @autoclosure () throws -> T,
                                    _ message: @autoclosure () -> String = "",
                                    file: StaticString = #filePath, line: UInt = #line,
                                    _ errorHandler: (Error) -> Void = { _ in }) {}

public func XCTAssertNoThrow<T>(_ expression: @autoclosure () throws -> T,
                                _ message: @autoclosure () -> String = "",
                                file: StaticString = #filePath, line: UInt = #line) {}

public func XCTUnwrap<T>(_ expression: @autoclosure () throws -> T?,
                         _ message: @autoclosure () -> String = "",
                         file: StaticString = #filePath, line: UInt = #line) throws -> T {
    throw XCTSkipError(message: "XCTUnwrap has no value in a typecheck")
}

public func XCTSkip(_ message: String? = nil, file: StaticString = #filePath,
                    line: UInt = #line) throws -> Never {
    throw XCTSkipError(message: message)
}

public struct XCTSkipError: Error {
    public let message: String?
    public init(message: String?) { self.message = message }
}

open class XCTest {
    public init() {}
}

open class XCTestCase: XCTest {
    open var continueAfterFailure: Bool = true
    open var name: String = ""
    open func setUp() {}
    open func tearDown() {}
    open func addTeardownBlock(_ block: @escaping () async throws -> Void) {}
    open func measure(_ block: () -> Void) {}
    open func measureMetrics(_ metrics: [String], automaticallyStartMeasuring: Bool,
                             for block: () -> Void) {}
    open func expectation(description: String) -> XCTestExpectation {
        XCTestExpectation(description: description)
    }
    open func wait(for expectations: [XCTestExpectation], timeout: TimeInterval) {}
    open func waitForExpectations(timeout: TimeInterval, handler: ((Error?) -> Void)? = nil) {}
}

open class XCTestExpectation {
    public let description: String
    open var expectedFulfillmentCount: Int = 1
    open var assertForOverFulfill: Bool = true
    open var isInverted: Bool = false
    public init(description: String) { self.description = description }
    open func fulfill() {}
}

open class XCTWaiter {
    public enum Result { case completed, timedOut, incorrectOrder, invertedFulfillment, interrupted }
    public init() {}
    @discardableResult
    open func wait(for expectations: [XCTestExpectation], timeout: TimeInterval,
                   enforceOrder: Bool = false) -> Result { .completed }
}

public struct XCTAttachment {
    public enum Lifetime { case deleteOnSuccess, keepAlways }
    public var name: String?
    public var lifetime: Lifetime = .deleteOnSuccess
    public init(data: Data) {}
    public init(string: String) {}
    public init(contentsOfFile path: String) throws {}
}
