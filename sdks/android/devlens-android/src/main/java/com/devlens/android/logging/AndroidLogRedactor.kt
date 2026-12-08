package com.devlens.android.logging

object AndroidLogRedactor {
    // Same 12 sensitive keys as Flutter SDK
    private val sensitiveKeys = setOf(
        "password", "token", "access_token", "refresh_token", "authorization",
        "cookie", "secret", "api_key", "client_secret", "session_token", "auth", "credential",
    )
    private const val REDACTED = "[REDACTED]"
    private const val MAX_MESSAGE_LENGTH = 4096
    private const val MAX_STACK_TRACE_LINES = 50

    fun redactContext(context: Map<String, Any?>): Map<String, Any?> {
        return context.mapValues { (key, value) ->
            if (sensitiveKeys.contains(key.lowercase())) REDACTED else value
        }
    }

    fun truncateMessage(message: String): String {
        return if (message.length > MAX_MESSAGE_LENGTH) message.take(MAX_MESSAGE_LENGTH) + "…" else message
    }

    fun truncateStackTrace(stackTrace: String): String {
        val lines = stackTrace.lines()
        return if (lines.size > MAX_STACK_TRACE_LINES) {
            lines.take(MAX_STACK_TRACE_LINES).joinToString("\n") + "\n... (truncated)"
        } else {
            stackTrace
        }
    }
}
