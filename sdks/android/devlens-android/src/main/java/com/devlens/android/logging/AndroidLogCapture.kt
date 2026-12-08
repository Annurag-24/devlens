package com.devlens.android.logging

import com.devlens.android.protocol.EventEnvelopeBuilder
import org.json.JSONObject
import java.util.Date
import java.util.UUID
import java.util.concurrent.atomic.AtomicInteger

enum class DevLensLogLevel(val jsonValue: String) {
    VERBOSE("verbose"),
    DEBUG("debug"),
    INFO("info"),
    WARNING("warning"),
    ERROR("error"),
    FATAL("fatal"),
}

class AndroidLogCapture(
    private val onEvent: (json: String) -> Unit,
) {
    private val sequence = AtomicInteger(0)
    private val droppedCount = AtomicInteger(0)
    private val queueSize = AtomicInteger(0)
    private val maxQueueSize = 1000

    // Queue tracking — actual sending is synchronous via onEvent callback
    // Queue size is a semaphore-style counter to enforce the 1000-item bound.
    // When maxQueueSize reached, we drop and count.

    fun capture(
        sessionId: String,
        deviceId: String,
        level: DevLensLogLevel,
        tag: String,
        message: String,
        context: Map<String, Any?> = emptyMap(),
        throwable: Throwable? = null,
        correlationId: String? = null,
    ) {
        val current = queueSize.incrementAndGet()
        if (current > maxQueueSize) {
            queueSize.decrementAndGet()
            droppedCount.incrementAndGet()
            return
        }

        val seq = sequence.incrementAndGet()
        val now = Date()
        val redactedContext = AndroidLogRedactor.redactContext(context)
        val truncatedMessage = AndroidLogRedactor.truncateMessage(message)

        val payload = JSONObject().apply {
            put("logId", UUID.randomUUID().toString())
            put("level", level.jsonValue)
            put("message", truncatedMessage)
            put("loggerName", tag)
            put("timestamp", EventEnvelopeBuilder.formatTimestamp(now))
            put("sequenceNumber", seq)
            throwable?.let {
                put("errorMessage", it.message ?: it.javaClass.simpleName)
                val trace = it.stackTraceToString()
                put("errorStackTrace", AndroidLogRedactor.truncateStackTrace(trace))
            }
            if (redactedContext.isNotEmpty()) {
                val extra = JSONObject()
                redactedContext.forEach { (k, v) -> extra.putOpt(k, v) }
                put("extra", extra)
            }
        }

        val envelope = EventEnvelopeBuilder.build(
            sessionId = sessionId,
            deviceId = deviceId,
            module = "logs",
            eventType = "logEmitted",
            payload = payload,
            correlationId = correlationId,
            timestamp = now,
        )
        onEvent(envelope)
        queueSize.decrementAndGet()
    }

    fun droppedCount(): Int = droppedCount.get()
}
