package com.devlens.android

data class DevLensAndroidConfig(
    val host: String,
    val port: Int = 8765,
    val pairingToken: String,
    val appId: String = "",
    val appName: String = "AndroidApp",
    val appVersion: String = "1.0.0",
    val enableInRelease: Boolean = false,
    val maxReconnectAttempts: Int = 10,
    val initialReconnectDelayMs: Long = 1000L,
    val maxReconnectDelayMs: Long = 30000L,
    val enableNetworkCapture: Boolean = true,
    val enableLogCapture: Boolean = true,
    val enablePerformanceCapture: Boolean = true,
    val enableDeviceMetadata: Boolean = true,
    val captureRequestBodies: Boolean = false,
    val captureResponseBodies: Boolean = false,
    val maxBodyBytes: Int = 32768,
    val enableTls: Boolean = false,
    /** SHA-256 fingerprint of the trusted server certificate.
     * Format: "AA:BB:CC:..." (colon-delimited hex, uppercase).
     * Required when enableTls=true.
     */
    val trustedCertificateFingerprint: String? = null,
) {
    val wsUri: String get() {
        val scheme = if (enableTls) "wss" else "ws"
        return "$scheme://$host:$port/devlens"
    }
}
