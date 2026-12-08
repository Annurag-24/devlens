package com.devlens.android.custom

data class CustomEventData(
    val eventId: String,
    val eventName: String,
    val eventType: String,
    val category: String?,
    val description: String?,
    val attributes: Map<String, Any?>,
    val correlationId: String?,
    val sdkVersion: String,
    val timestamp: Long,
)
