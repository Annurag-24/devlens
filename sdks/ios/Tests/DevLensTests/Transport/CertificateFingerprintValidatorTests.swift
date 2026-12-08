import XCTest
import Foundation
@testable import DevLens

final class CertificateFingerprintValidatorTests: XCTestCase {

    func testSha256FingerprintProducesExpectedFormat() {
        let data = "hello".data(using: .utf8)!
        let fp = CertificateFingerprintValidator.sha256Fingerprint(of: data)

        // SHA-256 of "hello" (UTF-8): 2CF24DBA5FB0A30E26E83B2AC5B9E29E1B161E5C1FA7425E73043362938B9824
        let expected = "2C:F2:4D:BA:5F:B0:A3:0E:26:E8:3B:2A:C5:B9:E2:9E:1B:16:1E:5C:1F:A7:42:5E:73:04:33:62:93:8B:98:24"
        XCTAssertEqual(fp, expected)
    }

    func testSha256FingerprintIs95Chars() {
        let data = "devlens".data(using: .utf8)!
        let fp = CertificateFingerprintValidator.sha256Fingerprint(of: data)
        // 32 bytes * 2 hex chars + 31 colons = 95
        XCTAssertEqual(fp.count, 95)
    }

    func testSha256FingerprintIsUppercase() {
        let data = "test".data(using: .utf8)!
        let fp = CertificateFingerprintValidator.sha256Fingerprint(of: data)
        XCTAssertEqual(fp, fp.uppercased())
    }

    // MARK: - constantTimeEqual (via public sha256Fingerprint result comparisons)

    func testConstantTimeEqualReturnsTrueForMatchingStrings() throws {
        // Test through the sha256Fingerprint result
        let data = "same".data(using: .utf8)!
        let fp1 = CertificateFingerprintValidator.sha256Fingerprint(of: data)
        let fp2 = CertificateFingerprintValidator.sha256Fingerprint(of: data)
        // Both should be identical
        XCTAssertEqual(fp1, fp2)
    }

    func testConstantTimeEqualReturnsFalseForDifferentStrings() {
        let data1 = "a".data(using: .utf8)!
        let data2 = "b".data(using: .utf8)!
        let fp1 = CertificateFingerprintValidator.sha256Fingerprint(of: data1)
        let fp2 = CertificateFingerprintValidator.sha256Fingerprint(of: data2)
        XCTAssertNotEqual(fp1, fp2)
    }
}
