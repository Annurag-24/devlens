package com.devlens.android.protocol

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Date

class EventEnvelopeBuilderTest {

    @Test
    fun `builds envelope with correct required fields`() {
        val payload = JSONObject().apply { put("message", "hello") }
        val json = EventEnvelopeBuilder.build(
            sessionId = "sess-001",
            deviceId = "dev-001",
            module = "logs",
            eventType = "logEmitted",
            payload = payload,
        )
        val obj = JSONObject(json)
        assertEquals("1.0.0", obj.getString("protocolVersion"))
        assertEquals("sess-001", obj.getString("sessionId"))
        assertEquals("dev-001", obj.getString("deviceId"))
        assertEquals("logs", obj.getString("module"))
        assertEquals("logEmitted", obj.getString("eventType"))
        assertTrue(obj.has("eventId"))
        assertTrue(obj.has("timestamp"))
        assertEquals("hello", obj.getJSONObject("payload").getString("message"))
    }

    @Test
    fun `omits correlationId when null`() {
        val json = EventEnvelopeBuilder.build(
            sessionId = "s",
            deviceId = "d",
            module = "logs",
            eventType = "logEmitted",
            payload = JSONObject(),
        )
        val obj = JSONObject(json)
        assertFalse("correlationId must be omitted when null", obj.has("correlationId"))
    }

    @Test
    fun `includes correlationId when provided`() {
        val json = EventEnvelopeBuilder.build(
            sessionId = "s",
            deviceId = "d",
            module = "logs",
            eventType = "logEmitted",
            payload = JSONObject(),
            correlationId = "corr-123",
        )
        val obj = JSONObject(json)
        assertEquals("corr-123", obj.getString("correlationId"))
    }

    @Test
    fun `timestamp is UTC ISO 8601 with milliseconds`() {
        val json = EventEnvelopeBuilder.build(
            sessionId = "s",
            deviceId = "d",
            module = "network",
            eventType = "network.request.started",
            payload = JSONObject(),
            timestamp = Date(0),
        )
        val ts = JSONObject(json).getString("timestamp")
        // Date(0) = epoch: 1970-01-01T00:00:00.000Z
        assertEquals("1970-01-01T00:00:00.000Z", ts)
    }

    @Test
    fun `builds session hello with correct structure`() {
        val json = EventEnvelopeBuilder.buildSessionHello(
            deviceId = "dev-001",
            appId = "com.example.app",
            appName = "TestApp",
            appVersion = "1.0.0",
            platform = "android",
            osVersion = "Android 14",
            deviceModel = "Pixel 8",
            pairingToken = "token-abc",
            sessionRequestId = "req-001",
        )
        val obj = JSONObject(json)
        assertEquals("session.hello", obj.getString("type"))
        val payload = obj.getJSONObject("payload")
        assertEquals("1.0.0", payload.getString("protocolVersion"))
        assertEquals("android", payload.getString("platform"))
        assertEquals("token-abc", payload.getString("pairingToken"))
        assertTrue(payload.getJSONArray("capabilities").length() > 0)
    }

    @Test
    fun `network module value matches protocol`() {
        val json = EventEnvelopeBuilder.build(
            sessionId = "s",
            deviceId = "d",
            module = "network",
            eventType = "network.request.started",
            payload = JSONObject(),
        )
        assertEquals("network", JSONObject(json).getString("module"))
    }

    @Test
    fun `logs module value matches protocol`() {
        val json = EventEnvelopeBuilder.build(
            sessionId = "s",
            deviceId = "d",
            module = "logs",
            eventType = "logEmitted",
            payload = JSONObject(),
        )
        assertEquals("logs", JSONObject(json).getString("module"))
    }

    @Test
    fun `device module value matches protocol`() {
        val json = EventEnvelopeBuilder.build(
            sessionId = "s",
            deviceId = "d",
            module = "device",
            eventType = "device.info",
            payload = JSONObject(),
        )
        assertEquals("device", JSONObject(json).getString("module"))
    }
}
