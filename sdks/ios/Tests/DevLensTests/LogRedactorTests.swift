import XCTest
@testable import DevLens

final class LogRedactorTests: XCTestCase {

    func testRedactsAll12SensitiveKeys() {
        let sensitiveKeys = ["password", "token", "access_token", "refresh_token", "authorization",
                             "cookie", "secret", "api_key", "client_secret", "session_token", "auth", "credential"]
        let context = Dictionary(uniqueKeysWithValues: sensitiveKeys.map { ($0, "secret-value" as Any) })
        let redacted = LogRedactor.redactContext(context)
        for key in sensitiveKeys {
            XCTAssertEqual("[REDACTED]", redacted[key] as? String, "Key '\(key)' should be redacted")
        }
    }

    func testPreservesNonSensitiveKeys() {
        let context: [String: Any] = ["userId": "123", "cartItems": 3]
        let redacted = LogRedactor.redactContext(context)
        XCTAssertEqual("123", redacted["userId"] as? String)
        XCTAssertEqual(3, redacted["cartItems"] as? Int)
    }

    func testTruncatesLongMessages() {
        let long = String(repeating: "x", count: 5000)
        let truncated = LogRedactor.truncateMessage(long)
        XCTAssertTrue(truncated.count <= 4097)
        XCTAssertTrue(truncated.hasSuffix("…"))
    }

    func testPreservesShortMessages() {
        let short = "hello world"
        XCTAssertEqual(short, LogRedactor.truncateMessage(short))
    }

    func testTruncatesStackTraces() {
        let lines = (1...100).map { "at com.example.Class.method(File.swift:\($0))" }
        let trace = lines.joined(separator: "\n")
        let truncated = LogRedactor.truncateStackTrace(trace)
        let resultLines = truncated.components(separatedBy: "\n")
        XCTAssertTrue(resultLines.count <= 51) // 50 lines + truncation note
        XCTAssertTrue(truncated.contains("truncated"))
    }

    func testRedactionCaseInsensitive() {
        let context: [String: Any] = ["PASSWORD": "secret", "Token": "abc"]
        let redacted = LogRedactor.redactContext(context)
        XCTAssertEqual("[REDACTED]", redacted["PASSWORD"] as? String)
        XCTAssertEqual("[REDACTED]", redacted["Token"] as? String)
    }
}
