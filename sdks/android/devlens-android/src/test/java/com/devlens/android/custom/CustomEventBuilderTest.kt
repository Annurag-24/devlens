package com.devlens.android.custom

import org.junit.Assert.*
import org.junit.Test

class CustomEventBuilderTest {

    @Test
    fun `buildTrack sets correct eventType`() {
        val event = CustomEventBuilder.buildTrack(
            eventName = "checkout_started",
            category = "commerce",
            description = "User started checkout",
            attributes = mapOf("total" to 99.99),
            correlationId = "corr-1",
            sdkVersion = "0.1.0",
        )
        assertEquals("track", event.eventType)
        assertEquals("checkout_started", event.eventName)
        assertEquals("commerce", event.category)
        assertEquals("corr-1", event.correlationId)
    }

    @Test
    fun `buildBreadcrumb sets correct eventType`() {
        val event = CustomEventBuilder.buildBreadcrumb(
            message = "screen_shown",
            category = "navigation",
            data = mapOf("screen" to "HomeScreen"),
            correlationId = null,
            sdkVersion = "0.1.0",
        )
        assertEquals("breadcrumb", event.eventType)
        assertEquals("screen_shown", event.eventName)
        assertNull(event.correlationId)
        assertNull(event.description)
    }

    @Test
    fun `redactAttributes redacts password key`() {
        val result = CustomEventBuilder.redactAttributes(mapOf("password" to "secret"))
        assertEquals("[REDACTED]", result["password"])
    }

    @Test
    fun `redactAttributes redacts token key`() {
        val result = CustomEventBuilder.redactAttributes(mapOf("authToken" to "tok-123"))
        assertEquals("[REDACTED]", result["authToken"])
    }

    @Test
    fun `redactAttributes passes non-sensitive keys`() {
        val result = CustomEventBuilder.redactAttributes(mapOf("name" to "Alice", "amount" to 42))
        assertEquals("Alice", result["name"])
        assertEquals(42, result["amount"])
    }

    @Test
    fun `buildTrack truncates long description`() {
        val longDesc = "x".repeat(2000)
        val event = CustomEventBuilder.buildTrack(
            eventName = "evt",
            category = null,
            description = longDesc,
            attributes = emptyMap(),
            correlationId = null,
            sdkVersion = "0.1.0",
        )
        assertTrue(event.description!!.length <= 1000)
    }
}
