package com.devlens.android.transport

import org.junit.Assert.*
import org.junit.Assume.assumeTrue
import org.junit.BeforeClass
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.File
import java.nio.file.Files
import java.security.MessageDigest
import java.security.cert.CertificateException
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate

class FingerprintTrustManagerTest {

    companion object {
        private var testCert: X509Certificate? = null
        private var opensslAvailable = false

        @BeforeClass
        @JvmStatic
        fun setupCert() {
            opensslAvailable = runCatching {
                ProcessBuilder("which", "openssl").start().waitFor() == 0
            }.getOrDefault(false)

            if (!opensslAvailable) return

            val tmpDir = Files.createTempDirectory("devlens_test_cert").toFile()
            try {
                val certFile = File(tmpDir, "test.crt")
                val result = ProcessBuilder(
                    "openssl", "req", "-x509",
                    "-newkey", "rsa:2048",
                    "-keyout", "/dev/null",
                    "-out", certFile.absolutePath,
                    "-days", "1",
                    "-nodes",
                    "-subj", "/CN=devlens-test"
                ).redirectErrorStream(true).start().waitFor()

                if (result == 0 && certFile.exists()) {
                    val cf = CertificateFactory.getInstance("X.509")
                    testCert = cf.generateCertificate(certFile.inputStream()) as X509Certificate
                }
            } finally {
                tmpDir.deleteRecursively()
            }
        }

        private fun computeFingerprint(bytes: ByteArray): String {
            val digest = MessageDigest.getInstance("SHA-256")
            val hash = digest.digest(bytes)
            return hash.joinToString(":") { "%02X".format(it) }
        }
    }

    @Test
    fun `accepts cert with matching fingerprint`() {
        assumeTrue("openssl not available", opensslAvailable)
        assumeTrue("cert generation failed", testCert != null)
        val cert = testCert!!
        val fingerprint = computeFingerprint(cert.encoded)
        val manager = FingerprintTrustManager(fingerprint)
        manager.checkServerTrusted(arrayOf(cert), "RSA")
    }

    @Test(expected = CertificateException::class)
    fun `throws CertificateException on fingerprint mismatch`() {
        assumeTrue("openssl not available", opensslAvailable)
        assumeTrue("cert generation failed", testCert != null)
        val manager = FingerprintTrustManager(
            "AA:BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77:88:99:" +
            "AA:BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77:88:99"
        )
        manager.checkServerTrusted(arrayOf(testCert!!), "RSA")
    }

    @Test(expected = CertificateException::class)
    fun `throws CertificateException on empty chain`() {
        val manager = FingerprintTrustManager("AA:BB:CC")
        manager.checkServerTrusted(emptyArray(), "RSA")
    }

    @Test
    fun `fingerprint matching is case-insensitive via normalization`() {
        assumeTrue("openssl not available", opensslAvailable)
        assumeTrue("cert generation failed", testCert != null)
        val cert = testCert!!
        val fingerprint = computeFingerprint(cert.encoded).lowercase()
        val manager = FingerprintTrustManager(fingerprint)
        manager.checkServerTrusted(arrayOf(cert), "RSA")
    }

    @Test
    fun `getAcceptedIssuers returns empty array`() {
        val manager = FingerprintTrustManager("AA:BB")
        assertTrue(manager.acceptedIssuers.isEmpty())
    }
}
