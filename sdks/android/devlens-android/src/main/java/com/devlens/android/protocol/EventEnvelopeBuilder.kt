package com.devlens.android.protocol

import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

object EventEnvelopeBuilder {
    private const val PROTOCOL_VERSION = "1.0.0"

    // Timestamp format matches Dart's DateTime.toUtc().toIso8601String()
    private val utcFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("UTC")
    }

    fun formatTimestamp(date: Date): String = synchronized(utcFormat) { utcFormat.format(date) }

    fun build(
        sessionId: String,
        deviceId: String,
        module: String,
        eventType: String,
        payload: JSONObject,
        correlationId: String? = null,
        eventId: String = UUID.randomUUID().toString(),
        timestamp: Date = Date(),
    ): String {
        val json = JSONObject()
        json.put("protocolVersion", PROTOCOL_VERSION)
        json.put("sessionId", sessionId)
        json.put("deviceId", deviceId)
        json.put("eventId", eventId)
        // correlationId omitted entirely when null — matches Dart's `if (correlationId != null)`
        if (correlationId != null) json.put("correlationId", correlationId)
        json.put("module", module)
        json.put("eventType", eventType)
        json.put("timestamp", formatTimestamp(timestamp))
        json.put("payload", payload)
        return json.toString()
    }

    fun buildSessionHello(
        deviceId: String,
        appId: String,
        appName: String,
        appVersion: String,
        platform: String,
        osVersion: String,
        deviceModel: String,
        pairingToken: String,
        sessionRequestId: String,
        sdkVersion: String = "0.1.0",
    ): String {
        val payload = JSONObject().apply {
            put("protocolVersion", PROTOCOL_VERSION)
            put("sdkVersion", sdkVersion)
            put("deviceId", deviceId)
            put("appId", appId)
            put("appName", appName)
            put("appVersion", appVersion)
            put("platform", platform)
            put("osVersion", osVersion)
            put("deviceModel", deviceModel)
            put("sessionRequestId", sessionRequestId)
            put("pairingToken", pairingToken)
            put("capabilities", org.json.JSONArray(listOf("network", "logs", "performance", "device")))
        }
        return MessageSerializer.wrapMessage("session.hello", payload)
    }

    fun buildHeartbeatPong(): String {
        val payload = JSONObject()
        payload.put("timestamp", formatTimestamp(Date()))
        return MessageSerializer.wrapMessage("heartbeat.pong", payload)
    }
}
