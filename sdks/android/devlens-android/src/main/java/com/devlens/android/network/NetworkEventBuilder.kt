package com.devlens.android.network

import com.devlens.android.protocol.EventEnvelopeBuilder
import org.json.JSONObject
import java.util.Date

object NetworkEventBuilder {
    fun buildRequest(
        sessionId: String,
        deviceId: String,
        requestId: String,
        method: String,
        url: String,
        headers: Map<String, String>,
        body: String? = null,
        bodyTruncated: Boolean = false,
        bodySize: Int? = null,
        captureAdapter: String = "okhttp",
        appVersion: String = "",
        correlationId: String? = null,
        timestamp: Date = Date(),
    ): String {
        val parsedUrl = parseUrl(url)
        val redactedHeaders = NetworkRedactor.redactHeaders(headers)
        val redactedQueryParams = NetworkRedactor.redactQueryParams(parsedUrl.queryParams)
        val redactedUrl = NetworkRedactor.redactUrl(url)

        val payload = JSONObject().apply {
            put("requestId", requestId)
            put("method", method.uppercase())
            put("url", redactedUrl)
            put("scheme", parsedUrl.scheme)
            put("host", parsedUrl.host)
            put("port", parsedUrl.port)
            put("path", parsedUrl.path)
            put("queryParameters", JSONObject(redactedQueryParams))
            put("requestHeaders", JSONObject(redactedHeaders))
            if (body != null) put("requestBody", body)
            put("requestBodyTruncated", bodyTruncated)
            if (bodySize != null) put("requestBodySize", bodySize)
            put("requestTimestamp", EventEnvelopeBuilder.formatTimestamp(timestamp))
            put("captureAdapter", captureAdapter)
            put("sdkVersion", "0.1.0")
            put("platform", "android")
            put("appVersion", appVersion)
        }

        return EventEnvelopeBuilder.build(
            sessionId = sessionId,
            deviceId = deviceId,
            module = "network",
            eventType = "network.request.started",
            payload = payload,
            correlationId = correlationId,
            timestamp = timestamp,
        )
    }

    fun buildResponse(
        sessionId: String,
        deviceId: String,
        requestId: String,
        statusCode: Int,
        headers: Map<String, String>,
        body: String? = null,
        bodyTruncated: Boolean = false,
        bodySize: Int? = null,
        durationMs: Long,
        correlationId: String? = null,
        timestamp: Date = Date(),
    ): String {
        val redactedHeaders = NetworkRedactor.redactHeaders(headers)
        val payload = JSONObject().apply {
            put("requestId", requestId)
            put("statusCode", statusCode)
            put("responseHeaders", JSONObject(redactedHeaders))
            if (body != null) put("responseBody", body)
            put("responseBodyTruncated", bodyTruncated)
            if (bodySize != null) put("responseBodySize", bodySize)
            put("responseTimestamp", EventEnvelopeBuilder.formatTimestamp(timestamp))
            put("durationMs", durationMs)
        }
        return EventEnvelopeBuilder.build(
            sessionId = sessionId,
            deviceId = deviceId,
            module = "network",
            eventType = "network.response.received",
            payload = payload,
            correlationId = correlationId,
            timestamp = timestamp,
        )
    }

    fun buildFailure(
        sessionId: String,
        deviceId: String,
        requestId: String,
        errorMessage: String,
        durationMs: Long?,
        correlationId: String? = null,
        timestamp: Date = Date(),
    ): String {
        val payload = JSONObject().apply {
            put("requestId", requestId)
            put("failureType", "unknown")
            put("errorMessage", errorMessage)
            put("failureTimestamp", EventEnvelopeBuilder.formatTimestamp(timestamp))
            if (durationMs != null) put("durationMs", durationMs)
        }
        return EventEnvelopeBuilder.build(
            sessionId = sessionId,
            deviceId = deviceId,
            module = "network",
            eventType = "network.request.failed",
            payload = payload,
            correlationId = correlationId,
            timestamp = timestamp,
        )
    }

    private data class ParsedUrl(
        val scheme: String,
        val host: String,
        val port: Int,
        val path: String,
        val queryParams: Map<String, String>,
    )

    private fun parseUrl(url: String): ParsedUrl {
        return try {
            val uri = java.net.URI(url)
            val scheme = uri.scheme ?: "https"
            val host = uri.host ?: ""
            val port = when {
                uri.port != -1 -> uri.port
                scheme == "https" -> 443
                else -> 80
            }
            val path = uri.path?.takeIf { it.isNotEmpty() } ?: "/"
            val queryParams = uri.query?.split("&")
                ?.mapNotNull { param ->
                    val parts = param.split("=", limit = 2)
                    if (parts.size == 2) parts[0] to parts[1] else null
                }?.toMap() ?: emptyMap()
            ParsedUrl(scheme, host, port, path, queryParams)
        } catch (_: Exception) {
            ParsedUrl("https", "", 443, "/", emptyMap())
        }
    }
}
