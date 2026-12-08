package com.devlens.android.protocol

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SessionHelloTest {

    @Test
    fun `session hello matches protocol fixture structure`() {
        val json = EventEnvelopeBuilder.buildSessionHello(
            deviceId = "device-test-001",
            appId = "com.example.testapp",
            appName = "TestApp",
            appVersion = "1.0.0",
            platform = "android",
            osVersion = "Android 14",
            deviceModel = "Pixel 8",
            pairingToken = "test-token-abc",
            sessionRequestId = "req-test-001",
        )
        val obj = JSONObject(json)
        assertEquals("session.hello", obj.getString("type"))

        val payload = obj.getJSONObject("payload")
        // Must match the fixture session_hello.json field names exactly
        assertEquals("1.0.0", payload.getString("protocolVersion"))
        assertEquals("0.1.0", payload.getString("sdkVersion"))
        assertEquals("device-test-001", payload.getString("deviceId"))
        assertEquals("com.example.testapp", payload.getString("appId"))
        assertEquals("TestApp", payload.getString("appName"))
        assertEquals("1.0.0", payload.getString("appVersion"))
        assertEquals("android", payload.getString("platform"))
        assertEquals("Android 14", payload.getString("osVersion"))
        assertEquals("Pixel 8", payload.getString("deviceModel"))
        assertEquals("req-test-001", payload.getString("sessionRequestId"))
        assertEquals("test-token-abc", payload.getString("pairingToken"))
        assertTrue(payload.has("capabilities"))
    }

    @Test
    fun `capabilities array is present and non-empty`() {
        val json = EventEnvelopeBuilder.buildSessionHello(
            deviceId = "d", appId = "com.app", appName = "App", appVersion = "1.0",
            platform = "android", osVersion = "14", deviceModel = "Pixel",
            pairingToken = "tok", sessionRequestId = "req",
        )
        val capabilities = JSONObject(json).getJSONObject("payload").getJSONArray("capabilities")
        assertTrue(capabilities.length() > 0)
        // Should include at least network and logs
        val caps = (0 until capabilities.length()).map { capabilities.getString(it) }.toSet()
        assertTrue(caps.contains("network"))
        assertTrue(caps.contains("logs"))
    }
}
