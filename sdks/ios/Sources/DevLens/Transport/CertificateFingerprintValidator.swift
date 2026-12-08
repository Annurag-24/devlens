import Foundation
import CommonCrypto

struct CertificateFingerprintValidator {

    static func validate(serverTrust: SecTrust, against trustedFingerprint: String) -> Bool {
        let chain: [SecCertificate]
        if #available(macOS 12.0, iOS 15.0, *) {
            guard let certChain = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate],
                  !certChain.isEmpty else {
                return false
            }
            chain = certChain
        } else {
            guard SecTrustGetCertificateCount(serverTrust) > 0,
                  let cert = SecTrustGetCertificateAtIndex(serverTrust, 0) else {
                return false
            }
            chain = [cert]
        }
        let cert = chain[0]
        let certData = SecCertificateCopyData(cert) as Data
        let actualFingerprint = sha256Fingerprint(of: certData)

        // Normalize both to no-colon uppercase for constant-time comparison
        let normalizedActual = actualFingerprint.uppercased().replacingOccurrences(of: ":", with: "")
        let normalizedTrusted = trustedFingerprint.uppercased().replacingOccurrences(of: ":", with: "")

        return constantTimeEqual(normalizedActual, normalizedTrusted)
    }

    static func sha256Fingerprint(of data: Data) -> String {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes {
            _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &digest)
        }
        return digest.map { String(format: "%02X", $0) }.joined(separator: ":")
    }

    private static func constantTimeEqual(_ a: String, _ b: String) -> Bool {
        guard a.count == b.count else { return false }
        return zip(a.unicodeScalars, b.unicodeScalars)
            .reduce(0) { $0 | ($1.0.value ^ $1.1.value) } == 0
    }
}
