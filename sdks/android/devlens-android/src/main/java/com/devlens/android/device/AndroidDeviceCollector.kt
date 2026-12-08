package com.devlens.android.device

import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.util.DisplayMetrics
import android.view.WindowManager
import com.devlens.android.protocol.EventEnvelopeBuilder
import org.json.JSONObject
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

class AndroidDeviceCollector(
    private val context: Context,
    private val appName: String,
    private val appVersion: String,
    private val buildNumber: String,
    private val packageId: String,
    private val onEvent: (String) -> Unit,
) {
    fun collect(sessionId: String, deviceId: String, correlationId: String? = null) {
        val now = Date()
        val metrics = getDisplayMetrics()
        val locale = Locale.getDefault()

        // Timezone: UTC offset string — e.g. "UTC+05:30"
        // TimeZone.getDefault().id returns IANA identifier on Android (e.g. "America/New_York")
        val tz = TimeZone.getDefault()
        val offsetMs = tz.rawOffset + (if (tz.inDaylightTime(now)) tz.dstSavings else 0)
        val offsetHours = offsetMs / 3600000
        val offsetMinutes = (Math.abs(offsetMs) % 3600000) / 60000
        val sign = if (offsetMs >= 0) "+" else "-"
        val tzString = "UTC$sign${Math.abs(offsetHours).toString().padStart(2, '0')}:${offsetMinutes.toString().padStart(2, '0')}"

        val orientation = when (context.resources.configuration.orientation) {
            Configuration.ORIENTATION_PORTRAIT -> "portrait"
            Configuration.ORIENTATION_LANDSCAPE -> "landscape"
            else -> null
        }

        val buildMode = if (isDebugBuild()) "debug" else "release"

        val payload = JSONObject().apply {
            put("eventId", UUID.randomUUID().toString())
            put("sessionId", sessionId)
            put("timestamp", EventEnvelopeBuilder.formatTimestamp(now))
            put("deviceId", deviceId)
            put("platform", "android")
            put("osVersion", "Android ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})")
            put("manufacturer", Build.MANUFACTURER)
            put("model", "${Build.MANUFACTURER} ${Build.MODEL}")
            // device name: not available without dangerous permissions on Android — omitted
            if (metrics != null) {
                put("physicalScreenWidth", metrics.widthPixels.toDouble())
                put("physicalScreenHeight", metrics.heightPixels.toDouble())
                put("devicePixelRatio", metrics.density.toDouble())
                put("logicalScreenWidth", metrics.widthPixels / metrics.density.toDouble())
                put("logicalScreenHeight", metrics.heightPixels / metrics.density.toDouble())
            }
            if (orientation != null) put("screenOrientation", orientation)
            put("locale", locale.toString())
            put("languageCode", locale.language)
            if (locale.country.isNotEmpty()) put("countryCode", locale.country)
            put("timezone", tzString)
            put("appName", appName)
            put("appVersion", appVersion)
            put("buildNumber", buildNumber)
            put("packageId", packageId)
            put("buildMode", buildMode)
            // flutterVersion and dartVersion: not applicable on native Android — omitted
            put("sdkVersion", "0.1.0")
            put("sequence", 1)
            if (correlationId != null) put("correlationId", correlationId)
        }

        val envelope = EventEnvelopeBuilder.build(
            sessionId = sessionId,
            deviceId = deviceId,
            module = "device",
            eventType = "device.info",
            payload = payload,
            correlationId = correlationId,
            timestamp = now,
        )
        onEvent(envelope)
    }

    private fun getDisplayMetrics(): DisplayMetrics? {
        return try {
            val wm = context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
            val dm = DisplayMetrics()
            @Suppress("DEPRECATION")
            wm?.defaultDisplay?.getRealMetrics(dm)
            dm
        } catch (_: Exception) {
            null
        }
    }

    private fun isDebugBuild(): Boolean {
        return try {
            val appInfo = context.applicationContext.applicationInfo
            (appInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
        } catch (_: Exception) {
            false
        }
    }
}
