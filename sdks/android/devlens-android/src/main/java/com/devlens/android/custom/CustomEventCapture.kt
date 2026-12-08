package com.devlens.android.custom

import com.devlens.android.transport.AndroidTransportClient
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

class CustomEventCapture(
    private val transport: AndroidTransportClient,
    private val deviceId: String,
    private val sdkVersion: String,
    private val getSessionId: () -> String?,
) {
    fun track(
        eventName: String,
        category: String?,
        description: String?,
        attributes: Map<String, Any?>,
        correlationId: String?,
    ) {
        val sid = getSessionId() ?: return
        val data = CustomEventBuilder.buildTrack(
            eventName, category, description, attributes, correlationId, sdkVersion
        )
        send(data, sid)
    }

    fun breadcrumb(
        message: String,
        category: String?,
        data: Map<String, Any?>,
        correlationId: String?,
    ) {
        val sid = getSessionId() ?: return
        val event = CustomEventBuilder.buildBreadcrumb(
            message, category, data, correlationId, sdkVersion
        )
        send(event, sid)
    }

    private fun send(data: CustomEventData, sessionId: String) {
        val timestampStr = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            .apply { timeZone = TimeZone.getTimeZone("UTC") }
            .format(Date(data.timestamp))
        val payload = JSONObject().apply {
            put("eventId", data.eventId)
            put("eventName", data.eventName)
            put("eventType", data.eventType)
            data.category?.let { put("category", it) }
            data.description?.let { put("description", it) }
            put("attributes", JSONObject(data.attributes.filterValues { it != null } as Map<*, *>))
            data.correlationId?.let { put("correlationId", it) }
            put("sdkVersion", data.sdkVersion)
            put("timestamp", timestampStr)
        }

        val envelope = JSONObject().apply {
            put("protocolVersion", "1.0.0")
            put("sessionId", sessionId)
            put("deviceId", deviceId)
            put("eventId", UUID.randomUUID().toString())
            put("module", "custom")
            put("eventType", "custom.${data.eventType}")
            put("timestamp", timestampStr)
            put("payload", payload)
        }

        transport.sendEvent(envelope.toString())
    }
}
