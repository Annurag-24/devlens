package com.devlens.android.network

object NetworkRedactor {
    // Same 14 headers as Flutter SDK
    private val sensitiveHeaders = setOf(
        "authorization", "cookie", "set-cookie", "x-api-key", "x-auth-token",
        "x-access-token", "x-refresh-token", "api-key", "api_key", "token",
        "password", "x-csrf-token",
    )
    private const val REDACTED = "[REDACTED]"
    private val binaryMagicBytes = listOf(
        byteArrayOf(0x89.toByte(), 0x50, 0x4E, 0x47),  // PNG
        byteArrayOf(0xFF.toByte(), 0xD8.toByte()),       // JPEG
        byteArrayOf(0x47, 0x49, 0x46),                  // GIF
        byteArrayOf(0x25, 0x50, 0x44, 0x46),            // PDF
        byteArrayOf(0x50, 0x4B, 0x03, 0x04),            // ZIP
    )

    fun redactHeaders(headers: Map<String, String>): Map<String, String> {
        return headers.mapValues { (key, value) ->
            if (sensitiveHeaders.contains(key.lowercase())) REDACTED else value
        }
    }

    fun isBinary(contentType: String?): Boolean {
        if (contentType == null) return false
        val ct = contentType.lowercase()
        return ct.startsWith("image/") || ct.startsWith("audio/") ||
            ct.startsWith("video/") || ct == "application/octet-stream" ||
            ct == "application/pdf"
    }
}
