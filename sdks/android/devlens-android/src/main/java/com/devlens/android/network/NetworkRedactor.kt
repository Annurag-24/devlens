package com.devlens.android.network

object NetworkRedactor {
    // Same 14 headers as Flutter SDK
    private val sensitiveHeaders = setOf(
        "authorization", "cookie", "set-cookie", "x-api-key", "x-auth-token",
        "x-access-token", "x-refresh-token", "api-key", "api_key", "token",
        "password", "x-csrf-token",
    )
    // Query parameter keys whose values must be redacted before transmission
    private val sensitiveQueryParams = setOf(
        "token", "access_token", "refresh_token", "api_key", "apikey", "api-key",
        "key", "code", "signature", "password", "passwd", "secret", "client_secret",
        "auth", "authorization", "session", "sessionid", "session_id",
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

    fun redactQueryParams(params: Map<String, String>): Map<String, String> {
        return params.mapValues { (key, value) ->
            if (sensitiveQueryParams.contains(key.lowercase())) REDACTED else value
        }
    }

    // Redact sensitive query parameter values in a full URL string
    fun redactUrl(url: String): String {
        val queryStart = url.indexOf('?')
        if (queryStart == -1) return url
        val base = url.substring(0, queryStart + 1)
        val query = url.substring(queryStart + 1)
        val redacted = query.split("&").joinToString("&") { param ->
            val eq = param.indexOf('=')
            if (eq == -1) return@joinToString param
            val key = param.substring(0, eq)
            val value = param.substring(eq + 1)
            if (sensitiveQueryParams.contains(key.lowercase())) "$key=$REDACTED" else "$key=$value"
        }
        return base + redacted
    }

    fun isBinary(contentType: String?): Boolean {
        if (contentType == null) return false
        val ct = contentType.lowercase()
        return ct.startsWith("image/") || ct.startsWith("audio/") ||
            ct.startsWith("video/") || ct == "application/octet-stream" ||
            ct == "application/pdf"
    }
}
