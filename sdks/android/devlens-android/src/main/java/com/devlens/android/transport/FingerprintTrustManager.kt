package com.devlens.android.transport

import java.security.MessageDigest
import java.security.cert.CertificateException
import java.security.cert.X509Certificate
import javax.net.ssl.X509TrustManager

class FingerprintTrustManager(private val trustedFingerprint: String) : X509TrustManager {

    override fun checkClientTrusted(chain: Array<X509Certificate>, authType: String) {}

    override fun getAcceptedIssuers(): Array<X509Certificate> = emptyArray()

    override fun checkServerTrusted(chain: Array<X509Certificate>, authType: String) {
        if (chain.isEmpty()) throw CertificateException("Empty certificate chain")

        val cert = chain[0]
        val actualFingerprint = computeFingerprint(cert.encoded)

        // Normalize both to no-colon uppercase for constant-time comparison
        val normalizedActual = actualFingerprint.uppercase().replace(":", "")
        val normalizedTrusted = trustedFingerprint.uppercase().replace(":", "")

        if (!constantTimeEquals(normalizedActual, normalizedTrusted)) {
            throw CertificateException(
                "Certificate fingerprint mismatch. Expected: $trustedFingerprint"
            )
        }
    }

    private fun computeFingerprint(certBytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256")
        val hash = digest.digest(certBytes)
        return hash.joinToString(":") { "%02X".format(it) }
    }

    private fun constantTimeEquals(a: String, b: String): Boolean {
        if (a.length != b.length) return false
        var result = 0
        for (i in a.indices) result = result or (a[i].code xor b[i].code)
        return result == 0
    }
}
