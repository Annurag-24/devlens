import XCTest
@testable import DevLens

final class NetworkRedactorTests: XCTestCase {

    func testRedactsAll14SensitiveHeaders() {
        let sensitiveHeaders = [
            "authorization", "cookie", "set-cookie", "proxy-authorization",
            "www-authenticate", "x-api-key", "x-auth-token", "x-access-token",
            "x-refresh-token", "x-session-token", "x-csrf-token", "x-secret-key",
            "x-client-secret", "api-key",
        ]
        let headers = Dictionary(uniqueKeysWithValues: sensitiveHeaders.map { ($0, "sensitive-value") })
        let redacted = NetworkRedactor.redactHeaders(headers)
        for key in sensitiveHeaders {
            XCTAssertEqual("[REDACTED]", redacted[key], "Header '\(key)' should be redacted")
        }
    }

    func testPreservesNonSensitiveHeaders() {
        let headers = ["Content-Type": "application/json", "Accept": "text/html"]
        let redacted = NetworkRedactor.redactHeaders(headers)
        XCTAssertEqual("application/json", redacted["Content-Type"])
        XCTAssertEqual("text/html", redacted["Accept"])
    }

    func testRedactionCaseInsensitive() {
        let headers = ["Authorization": "Bearer token", "Cookie": "session=abc"]
        let redacted = NetworkRedactor.redactHeaders(headers)
        XCTAssertEqual("[REDACTED]", redacted["Authorization"])
        XCTAssertEqual("[REDACTED]", redacted["Cookie"])
    }

    func testBinaryContentDetection() {
        XCTAssertTrue(NetworkRedactor.isBinaryContent("image/png"))
        XCTAssertTrue(NetworkRedactor.isBinaryContent("audio/mpeg"))
        XCTAssertTrue(NetworkRedactor.isBinaryContent("video/mp4"))
        XCTAssertTrue(NetworkRedactor.isBinaryContent("application/octet-stream"))
        XCTAssertFalse(NetworkRedactor.isBinaryContent("application/json"))
        XCTAssertFalse(NetworkRedactor.isBinaryContent("text/plain"))
    }
}
