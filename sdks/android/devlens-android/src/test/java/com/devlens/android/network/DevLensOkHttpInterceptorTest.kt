package com.devlens.android.network

import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList

class DevLensOkHttpInterceptorTest {

    private val server = MockWebServer()
    private val events = CopyOnWriteArrayList<String>()

    private val interceptor = DevLensOkHttpInterceptor(
        getSessionId = { "sess-test" },
        getDeviceId = { "dev-test" },
        getAppVersion = { "1.0.0" },
        getCorrelationId = { null },
        onEvent = { events.add(it) },
    )

    private val client = OkHttpClient.Builder()
        .addInterceptor(interceptor)
        .build()

    @Before
    fun setUp() {
        server.start()
    }

    @After
    fun tearDown() {
        server.shutdown()
        client.dispatcher.executorService.shutdown()
        client.connectionPool.evictAll()
    }

    @Test
    fun `emits request and response events for successful request`() {
        server.enqueue(MockResponse().setResponseCode(200).setBody("{}"))

        val request = Request.Builder()
            .url(server.url("/api/users"))
            .build()
        client.newCall(request).execute().close()

        assertEquals(2, events.size)

        val reqEnvelope = JSONObject(events[0])
        assertEquals("network", reqEnvelope.getString("module"))
        assertEquals("network.request.started", reqEnvelope.getString("eventType"))

        val respEnvelope = JSONObject(events[1])
        assertEquals("network.response.received", respEnvelope.getString("eventType"))

        val respPayload = respEnvelope.getJSONObject("payload")
        assertEquals(200, respPayload.getInt("statusCode"))
    }

    @Test
    fun `request event has correct URL fields`() {
        server.enqueue(MockResponse().setResponseCode(204))

        client.newCall(Request.Builder().url(server.url("/health")).build()).execute().close()

        val reqPayload = JSONObject(events[0]).getJSONObject("payload")
        assertEquals("GET", reqPayload.getString("method"))
        assertTrue(reqPayload.getString("url").contains("/health"))
        assertTrue(reqPayload.has("requestTimestamp"))
        assertEquals("okhttp", reqPayload.getString("captureAdapter"))
    }

    @Test
    fun `redacts Authorization header`() {
        server.enqueue(MockResponse().setResponseCode(200))

        client.newCall(
            Request.Builder()
                .url(server.url("/secure"))
                .header("Authorization", "Bearer secret-token")
                .build()
        ).execute().close()

        val reqHeaders = JSONObject(events[0]).getJSONObject("payload").getJSONObject("requestHeaders")
        assertEquals("[REDACTED]", reqHeaders.getString("Authorization"))
    }

    @Test
    fun `emits failure event for connection refused`() {
        // No server enqueued, server shut down
        server.shutdown()
        events.clear()

        val dummyInterceptor = DevLensOkHttpInterceptor(
            getSessionId = { "sess-test" },
            getDeviceId = { "dev-test" },
            getAppVersion = { "1.0.0" },
            getCorrelationId = { null },
            onEvent = { events.add(it) },
        )
        val failClient = OkHttpClient.Builder()
            .addInterceptor(dummyInterceptor)
            .build()

        try {
            failClient.newCall(Request.Builder().url("http://127.0.0.1:1").build()).execute()
        } catch (_: Exception) {}

        val failureEvents = events.filter {
            JSONObject(it).getString("eventType") == "network.request.failed"
        }
        assertTrue(failureEvents.isNotEmpty())
        failClient.dispatcher.executorService.shutdown()
    }

    @Test
    fun `skips capture when no session`() {
        val noSessionInterceptor = DevLensOkHttpInterceptor(
            getSessionId = { null },
            getDeviceId = { "dev" },
            getAppVersion = { "1.0" },
            getCorrelationId = { null },
            onEvent = { events.add(it) },
        )
        val noSessionClient = OkHttpClient.Builder()
            .addInterceptor(noSessionInterceptor)
            .build()

        server.enqueue(MockResponse().setResponseCode(200))
        noSessionClient.newCall(Request.Builder().url(server.url("/")).build()).execute().close()

        assertTrue(events.isEmpty())
        noSessionClient.dispatcher.executorService.shutdown()
        noSessionClient.connectionPool.evictAll()
    }

    @Test
    fun `includes correlation ID when set`() {
        val corrInterceptor = DevLensOkHttpInterceptor(
            getSessionId = { "sess" },
            getDeviceId = { "dev" },
            getAppVersion = { "1.0" },
            getCorrelationId = { "corr-checkout-001" },
            onEvent = { events.add(it) },
        )
        val corrClient = OkHttpClient.Builder().addInterceptor(corrInterceptor).build()
        server.enqueue(MockResponse().setResponseCode(200))
        corrClient.newCall(Request.Builder().url(server.url("/")).build()).execute().close()

        val reqEnvelope = JSONObject(events[0])
        assertEquals("corr-checkout-001", reqEnvelope.getString("correlationId"))
        corrClient.dispatcher.executorService.shutdown()
        corrClient.connectionPool.evictAll()
    }
}
