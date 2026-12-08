package com.devlens.android.performance

import android.app.ActivityManager
import android.content.Context
import android.os.Debug
import com.devlens.android.protocol.EventEnvelopeBuilder
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.util.Date
import java.util.UUID
import java.util.concurrent.atomic.AtomicInteger

/**
 * Collects memory metrics only. Frame metrics deferred (requires API 29+ Choreographer.FrameCallback
 * plus additional complexity). CPU unavailable via stable public API.
 *
 * Memory fields:
 * - processRssBytes: ActivityManager.MemoryInfo.availMem is system-wide; instead uses
 *   Debug.getPss() (Proportional Set Size) as the nearest available per-process metric.
 * - javaHeapUsedBytes: Runtime.getRuntime() used heap.
 * - nativeHeapBytes: Debug.getNativeHeapAllocatedSize().
 */
class AndroidPerformanceMonitor(
    private val context: Context,
    private val onEvent: (String) -> Unit,
) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val sequence = AtomicInteger(0)
    private val samplingIntervalMs = 2000L

    fun start(sessionId: String, deviceId: String) {
        scope.launch {
            while (isActive) {
                sample(sessionId, deviceId)
                delay(samplingIntervalMs)
            }
        }
    }

    fun stop() {
        scope.cancel()
    }

    private fun sample(sessionId: String, deviceId: String) {
        val now = Date()
        val seq = sequence.incrementAndGet()

        // PSS in KB → bytes
        val pssKb = Debug.getPss()
        val pssBytes = if (pssKb > 0) pssKb * 1024L else null

        // Java heap
        val rt = Runtime.getRuntime()
        val javaHeapUsed = rt.totalMemory() - rt.freeMemory()

        // Native heap
        val nativeHeap = Debug.getNativeHeapAllocatedSize()

        val payload = JSONObject().apply {
            put("eventId", UUID.randomUUID().toString())
            put("sessionId", sessionId)
            put("timestamp", EventEnvelopeBuilder.formatTimestamp(now))
            // processRssBytes: using PSS (Proportional Set Size in bytes) — not RSS.
            // True RSS is not available without /proc/self/status read on Android.
            if (pssBytes != null) put("processRssBytes", pssBytes)
            put("dartHeapUsedBytes", JSONObject.NULL)   // not applicable on native Android
            put("dartHeapCapacityBytes", JSONObject.NULL)
            put("measurementSource", "android_debug_pss_java_heap")
            put("sdkVersion", "0.1.0")
            put("platform", "android")
            put("sequence", seq)
            // Additional native fields (not in protocol but informative)
            put("javaHeapUsedBytes", javaHeapUsed)
            put("nativeHeapAllocatedBytes", nativeHeap)
        }

        val envelope = EventEnvelopeBuilder.build(
            sessionId = sessionId,
            deviceId = deviceId,
            module = "performance",
            eventType = "performance.memory.sample",
            payload = payload,
            timestamp = now,
        )
        onEvent(envelope)
    }
}
