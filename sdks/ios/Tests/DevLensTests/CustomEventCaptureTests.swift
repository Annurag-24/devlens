import XCTest
@testable import DevLens

final class CustomEventCaptureTests: XCTestCase {

    func test_redactAttributes_passesNonSensitiveKeys() {
        let result = CustomEventCapture.redactAttributes(["name": "Alice", "amount": 42])
        XCTAssertEqual(result["name"] as? String, "Alice")
        XCTAssertEqual(result["amount"] as? Int, 42)
    }

    func test_redactAttributes_redactsPasswordKey() {
        let result = CustomEventCapture.redactAttributes(["password": "secret123"])
        XCTAssertEqual(result["password"] as? String, "[REDACTED]")
    }

    func test_redactAttributes_redactsTokenSubstring() {
        let result = CustomEventCapture.redactAttributes(["authToken": "tok-abc"])
        XCTAssertEqual(result["authToken"] as? String, "[REDACTED]")
    }

    func test_redactAttributes_preservesMixedKeys() {
        let result = CustomEventCapture.redactAttributes([
            "username": "alice",
            "password": "secret",
            "total": 99.9,
        ])
        XCTAssertEqual(result["username"] as? String, "alice")
        XCTAssertEqual(result["password"] as? String, "[REDACTED]")
        XCTAssertNotNil(result["total"])
    }

    func test_redactAttributes_emptyReturnsEmpty() {
        let result = CustomEventCapture.redactAttributes([:])
        XCTAssertTrue(result.isEmpty)
    }
}
