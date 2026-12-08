package com.devlens.android.custom

import java.util.UUID

object CustomEventBuilder {
    private val sensitiveKeys = setOf(
        "password", "token", "secret", "key", "auth", "credential",
        "api_key", "apikey", "private", "ssn", "card", "cvv", "pin"
    )

    fun buildTrack(
        eventName: String,
        category: String?,
        description: String?,
        attributes: Map<String, Any?>,
        correlationId: String?,
        sdkVersion: String,
    ): CustomEventData = CustomEventData(
        eventId = UUID.randomUUID().toString(),
        eventName = eventName,
        eventType = "track",
        category = category,
        description = description?.take(1000),
        attributes = redactAttributes(attributes),
        correlationId = correlationId,
        sdkVersion = sdkVersion,
        timestamp = System.currentTimeMillis(),
    )

    fun buildBreadcrumb(
        message: String,
        category: String?,
        data: Map<String, Any?>,
        correlationId: String?,
        sdkVersion: String,
    ): CustomEventData = CustomEventData(
        eventId = UUID.randomUUID().toString(),
        eventName = message,
        eventType = "breadcrumb",
        category = category,
        description = null,
        attributes = redactAttributes(data),
        correlationId = correlationId,
        sdkVersion = sdkVersion,
        timestamp = System.currentTimeMillis(),
    )

    fun redactAttributes(attrs: Map<String, Any?>): Map<String, Any?> {
        if (attrs.isEmpty()) return attrs
        return attrs.mapValues { (key, value) ->
            if (sensitiveKeys.any { key.lowercase().contains(it) }) "[REDACTED]" else value
        }
    }
}
