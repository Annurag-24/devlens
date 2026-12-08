package com.devlens.android

import android.app.Application
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import com.devlens.android.custom.CustomEventCapture
import com.devlens.android.device.AndroidDeviceCollector
import com.devlens.android.logging.AndroidLogCapture
import com.devlens.android.logging.DevLensLogLevel
import com.devlens.android.network.DevLensOkHttpInterceptor
import com.devlens.android.performance.AndroidPerformanceMonitor
import com.devlens.android.session.DeviceIdManager
import com.devlens.android.transport.AndroidTransportClient
import com.devlens.android.transport.ConnectionState

object DevLensAndroid {
    @Volatile private var initialized = false
    @Volatile private var config: DevLensAndroidConfig? = null
    @Volatile private var transport: AndroidTransportClient? = null
    @Volatile private var logCapture: AndroidLogCapture? = null
    @Volatile private var deviceCollector: AndroidDeviceCollector? = null
    @Volatile private var performanceMonitor: AndroidPerformanceMonitor? = null
    @Volatile private var customCapture: CustomEventCapture? = null
    @Volatile private var deviceId: String = ""
    @Volatile private var sessionId: String? = null

    private val correlationStack = ThreadLocal<String?>()

    val activeCorrelationId: String? get() = correlationStack.get()

    fun init(application: Application, config: DevLensAndroidConfig) {
        // Safety gate: never activate in release builds unless explicitly opted in.
        // Prevents accidental data capture in production.
        val isDebuggable = application.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
        if (!isDebuggable && !config.enableInRelease) return

        if (initialized) return
        synchronized(this) {
            if (initialized) return
            this.config = config
            deviceId = DeviceIdManager.getOrCreate(application)

            val appInfo = resolveAppInfo(application, config)

            transport = AndroidTransportClient(
                config = config.copy(
                    appId = appInfo.appId,
                    appName = appInfo.appName,
                    appVersion = appInfo.appVersion,
                ),
                deviceId = deviceId,
                onSessionEstablished = { sid ->
                    sessionId = sid
                    if (config.enableDeviceMetadata) deviceCollector?.collect(sid, deviceId)
                },
                onAuthFailure = { code ->
                    android.util.Log.w("DevLens", "Auth failure: $code")
                },
            )

            logCapture = AndroidLogCapture(onEvent = { transport?.sendEvent(it) })

            deviceCollector = AndroidDeviceCollector(
                context = application,
                appName = appInfo.appName,
                appVersion = appInfo.appVersion,
                buildNumber = appInfo.buildNumber,
                packageId = appInfo.appId,
                onEvent = { transport?.sendEvent(it) },
            )

            if (config.enablePerformanceCapture) {
                performanceMonitor = AndroidPerformanceMonitor(
                    context = application,
                    onEvent = { transport?.sendEvent(it) },
                )
            }

            customCapture = CustomEventCapture(
                transport = transport!!,
                deviceId = deviceId,
                sdkVersion = appInfo.appVersion,
                getSessionId = { sessionId },
            )

            initialized = true
        }
    }

    fun startSession() {
        checkInit()
        transport?.connect()
    }

    fun log(
        level: DevLensLogLevel,
        tag: String,
        message: String,
        context: Map<String, Any?> = emptyMap(),
        throwable: Throwable? = null,
    ) {
        val sid = sessionId ?: return
        logCapture?.capture(
            sessionId = sid,
            deviceId = deviceId,
            level = level,
            tag = tag,
            message = message,
            context = context,
            throwable = throwable,
            correlationId = activeCorrelationId,
        )
    }

    fun track(
        eventName: String,
        category: String? = null,
        description: String? = null,
        attributes: Map<String, Any?> = emptyMap(),
    ) {
        customCapture?.track(eventName, category, description, attributes, activeCorrelationId)
    }

    fun breadcrumb(
        message: String,
        category: String? = null,
        data: Map<String, Any?> = emptyMap(),
    ) {
        customCapture?.breadcrumb(message, category, data, activeCorrelationId)
    }

    fun refreshDeviceInfo() {
        val sid = sessionId ?: return
        deviceCollector?.collect(sid, deviceId)
    }

    /**
     * Synchronous correlation context. Does NOT propagate across async boundaries or other threads.
     * For async use, see [withCorrelationAsync].
     */
    fun <T> withCorrelation(correlationId: String, block: () -> T): T {
        val previous = correlationStack.get()
        correlationStack.set(correlationId)
        return try {
            block()
        } finally {
            correlationStack.set(previous)
        }
    }

    /**
     * Async correlation context for suspend functions. Correlation is set before the block
     * and restored after. Does NOT propagate to child coroutines launched concurrently.
     */
    suspend fun <T> withCorrelationAsync(correlationId: String, block: suspend () -> T): T {
        val previous = correlationStack.get()
        correlationStack.set(correlationId)
        return try {
            block()
        } finally {
            correlationStack.set(previous)
        }
    }

    fun okHttpInterceptor(): DevLensOkHttpInterceptor {
        val cfg = config ?: throw DevLensConfigException("DevLens not initialized")
        return DevLensOkHttpInterceptor(
            getSessionId = { sessionId },
            getDeviceId = { deviceId },
            getAppVersion = { cfg.appVersion },
            getCorrelationId = { activeCorrelationId },
            onEvent = { transport?.sendEvent(it) },
            captureRequestBodies = cfg.captureRequestBodies,
            captureResponseBodies = cfg.captureResponseBodies,
            maxBodyBytes = cfg.maxBodyBytes,
        )
    }

    fun connectionState() = transport?.state

    fun dispose() {
        performanceMonitor?.stop()
        transport?.dispose()
        customCapture = null
        initialized = false
        sessionId = null
    }

    private fun checkInit() {
        if (!initialized) throw DevLensConfigException("DevLens not initialized — call init() first")
    }

    private data class AppInfo(
        val appId: String,
        val appName: String,
        val appVersion: String,
        val buildNumber: String,
    )

    private fun resolveAppInfo(application: Application, config: DevLensAndroidConfig): AppInfo {
        return try {
            val pm = application.packageManager
            val pInfo = pm.getPackageInfo(application.packageName, 0)
            val appLabel = pInfo.applicationInfo?.let { pm.getApplicationLabel(it).toString() } ?: config.appName
            @Suppress("DEPRECATION")
            AppInfo(
                appId = config.appId.ifEmpty { application.packageName },
                appName = config.appName.ifEmpty { appLabel },
                appVersion = config.appVersion.ifEmpty { pInfo.versionName ?: "1.0.0" },
                buildNumber = pInfo.versionCode.toString(),
            )
        } catch (_: PackageManager.NameNotFoundException) {
            AppInfo(
                appId = config.appId.ifEmpty { "unknown" },
                appName = config.appName,
                appVersion = config.appVersion,
                buildNumber = "0",
            )
        }
    }
}
