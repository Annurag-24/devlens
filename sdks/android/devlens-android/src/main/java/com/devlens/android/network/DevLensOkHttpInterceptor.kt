package com.devlens.android.network

import okhttp3.Interceptor
import okhttp3.Response
import java.io.IOException
import java.util.Date
import java.util.UUID

class DevLensOkHttpInterceptor(
    private val getSessionId: () -> String?,
    private val getDeviceId: () -> String,
    private val getAppVersion: () -> String,
    private val getCorrelationId: () -> String?,
    private val onEvent: (String) -> Unit,
    private val captureRequestBodies: Boolean = false,
    private val captureResponseBodies: Boolean = false,
    private val maxBodyBytes: Int = 32768,
) : Interceptor {

    override fun intercept(chain: Interceptor.Chain): Response {
        val sessionId = getSessionId() ?: return chain.proceed(chain.request())
        val deviceId = getDeviceId()
        val correlationId = getCorrelationId()
        val request = chain.request()
        val requestId = UUID.randomUUID().toString()
        val startTime = System.currentTimeMillis()
        val requestTimestamp = Date(startTime)

        val requestHeaders = request.headers.toMap()

        // Safe request body peek — does not consume original
        val (requestBody, bodyTruncated, bodySize) = if (captureRequestBodies) {
            peekRequestBody(request, maxBodyBytes)
        } else Triple(null, false, null)

        val requestJson = NetworkEventBuilder.buildRequest(
            sessionId = sessionId,
            deviceId = deviceId,
            requestId = requestId,
            method = request.method,
            url = request.url.toString(),
            headers = requestHeaders,
            body = requestBody,
            bodyTruncated = bodyTruncated,
            bodySize = bodySize,
            appVersion = getAppVersion(),
            correlationId = correlationId,
            timestamp = requestTimestamp,
        )
        onEvent(requestJson)

        val response: Response = try {
            chain.proceed(request)
        } catch (e: IOException) {
            val durationMs = System.currentTimeMillis() - startTime
            val failureJson = NetworkEventBuilder.buildFailure(
                sessionId = sessionId,
                deviceId = deviceId,
                requestId = requestId,
                errorMessage = e.message ?: "Network failure",
                durationMs = durationMs,
                correlationId = correlationId,
            )
            onEvent(failureJson)
            throw e
        }

        val durationMs = System.currentTimeMillis() - startTime
        val responseHeaders = response.headers.toMap()

        // peekBody does NOT consume the response body — safe for caller
        val (responseBody, respBodyTruncated, respBodySize) = if (captureResponseBodies) {
            peekResponseBody(response, maxBodyBytes)
        } else Triple(null, false, null)

        val responseJson = NetworkEventBuilder.buildResponse(
            sessionId = sessionId,
            deviceId = deviceId,
            requestId = requestId,
            statusCode = response.code,
            headers = responseHeaders,
            body = responseBody,
            bodyTruncated = respBodyTruncated,
            bodySize = respBodySize,
            durationMs = durationMs,
            correlationId = correlationId,
        )
        onEvent(responseJson)

        return response
    }

    private fun peekRequestBody(
        request: okhttp3.Request,
        maxBytes: Int,
    ): Triple<String?, Boolean, Int?> {
        val body = request.body ?: return Triple(null, false, null)
        val contentType = body.contentType()?.toString()
        if (NetworkRedactor.isBinary(contentType)) return Triple(null, false, null)
        return try {
            val buffer = okio.Buffer()
            body.writeTo(buffer)
            val totalSize = buffer.size.toInt()
            val truncated = totalSize > maxBytes
            val text = buffer.readUtf8(minOf(buffer.size, maxBytes.toLong()))
            Triple(text, truncated, totalSize)
        } catch (_: Exception) {
            Triple(null, false, null)
        }
    }

    private fun peekResponseBody(
        response: Response,
        maxBytes: Int,
    ): Triple<String?, Boolean, Int?> {
        val body = response.body ?: return Triple(null, false, null)
        val contentType = body.contentType()?.toString()
        if (NetworkRedactor.isBinary(contentType)) return Triple(null, false, null)
        return try {
            // peekBody creates a copy — does not consume original
            val peeked = response.peekBody(maxBytes.toLong())
            val text = peeked.string()
            val originalSize = body.contentLength().toInt().takeIf { it >= 0 }
            val truncated = originalSize != null && originalSize > maxBytes
            Triple(text, truncated, originalSize)
        } catch (_: Exception) {
            Triple(null, false, null)
        }
    }
}
