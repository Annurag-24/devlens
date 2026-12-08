package com.devlens.android.logging

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class AndroidLogRedactorTest {

    @Test
    fun `redacts all 12 sensitive context keys`() {
        val sensitiveKeys = listOf(
            "password", "token", "access_token", "refresh_token", "authorization",
            "cookie", "secret", "api_key", "client_secret", "session_token", "auth", "credential",
        )
        val context = sensitiveKeys.associateWith { "secret-value" }
        val redacted = AndroidLogRedactor.redactContext(context)
        sensitiveKeys.forEach { key ->
            assertEquals("[REDACTED]", redacted[key])
        }
    }

    @Test
    fun `preserves non-sensitive context keys`() {
        val context = mapOf("userId" to "123", "cartItems" to 3)
        val redacted = AndroidLogRedactor.redactContext(context)
        assertEquals("123", redacted["userId"])
        assertEquals(3, redacted["cartItems"])
    }

    @Test
    fun `truncates messages over 4096 characters`() {
        val long = "a".repeat(5000)
        val truncated = AndroidLogRedactor.truncateMessage(long)
        assertFalse(truncated.length > 4097)
        assert(truncated.endsWith("…"))
    }

    @Test
    fun `preserves messages under 4096 characters`() {
        val short = "hello world"
        assertEquals(short, AndroidLogRedactor.truncateMessage(short))
    }

    @Test
    fun `truncates stack traces over 50 lines`() {
        val stackTrace = (1..100).joinToString("\n") { "at com.example.Class.method(File.kt:$it)" }
        val truncated = AndroidLogRedactor.truncateStackTrace(stackTrace)
        val lines = truncated.lines().size
        assert(lines <= 51) // 50 + truncated line
        assert(truncated.contains("truncated"))
    }

    @Test
    fun `redaction is case-insensitive for keys`() {
        val context = mapOf("PASSWORD" to "secret", "Token" to "abc")
        val redacted = AndroidLogRedactor.redactContext(context)
        assertEquals("[REDACTED]", redacted["PASSWORD"])
        assertEquals("[REDACTED]", redacted["Token"])
    }
}
