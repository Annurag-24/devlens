package com.devlens.android.transport

import com.devlens.android.DevLensAndroidConfig
import com.devlens.android.protocol.EventEnvelopeBuilder
import com.devlens.android.protocol.MessageSerializer
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import okio.ByteString
import java.security.SecureRandom
import javax.net.ssl.SSLContext
import org.json.JSONObject
import java.util.UUID
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.min
import kotlin.math.pow
import kotlin.random.Random

class AndroidTransportClient(
    private val config: DevLensAndroidConfig,
    private val deviceId: String,
    private val onSessionEstablished: (sessionId: String) -> Unit,
    private val onAuthFailure: (errorCode: String) -> Unit,
) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val okHttpClient = buildOkHttpClient()
    private val intentionalDisconnect = AtomicBoolean(false)
    private val reconnectAttempt = AtomicInteger(0)
    private val sequence = AtomicInteger(0)

    // Bounded outbound queue — 500 items; drops oldest when full
    private val outboundQueue = ArrayBlockingQueue<String>(500)

    private val _state = MutableStateFlow(ConnectionState.Disconnected)
    val state: StateFlow<ConnectionState> = _state

    var currentSessionId: String? = null
        private set

    private var webSocket: WebSocket? = null

    fun connect() {
        if (_state.value != ConnectionState.Disconnected && _state.value != ConnectionState.Error) return
        intentionalDisconnect.set(false)
        reconnectAttempt.set(0)
        doConnect()
    }

    fun disconnect() {
        intentionalDisconnect.set(true)
        webSocket?.close(1000, "intentional")
        webSocket = null
        currentSessionId = null
        _state.value = ConnectionState.Disconnected
    }

    fun sendEvent(json: String) {
        if (_state.value != ConnectionState.Connected) return
        webSocket?.send(json) ?: run {
            if (!outboundQueue.offer(json)) {
                outboundQueue.poll()
                outboundQueue.offer(json)
            }
        }
    }

    fun nextSequence(): Int = sequence.incrementAndGet()

    private fun doConnect() {
        _state.value = ConnectionState.Connecting
        val request = Request.Builder().url(config.wsUri).build()
        webSocket = okHttpClient.newWebSocket(request, Listener())
    }

    private inner class Listener : WebSocketListener() {
        override fun onOpen(ws: WebSocket, response: Response) {
            _state.value = ConnectionState.Handshaking
            val hello = EventEnvelopeBuilder.buildSessionHello(
                deviceId = deviceId,
                appId = config.appId.ifEmpty { deviceId },
                appName = config.appName,
                appVersion = config.appVersion,
                platform = "android",
                osVersion = androidOsVersion(),
                deviceModel = androidDeviceModel(),
                pairingToken = config.pairingToken,
                sessionRequestId = UUID.randomUUID().toString(),
            )
            ws.send(hello)
        }

        override fun onMessage(ws: WebSocket, text: String) {
            handleIncoming(ws, text)
        }

        override fun onMessage(ws: WebSocket, bytes: ByteString) {
            handleIncoming(ws, bytes.utf8())
        }

        override fun onClosing(ws: WebSocket, code: Int, reason: String) {
            ws.close(1000, null)
        }

        override fun onClosed(ws: WebSocket, code: Int, reason: String) {
            webSocket = null
            if (!intentionalDisconnect.get()) scheduleReconnect()
            else _state.value = ConnectionState.Disconnected
        }

        override fun onFailure(ws: WebSocket, t: Throwable, response: Response?) {
            webSocket = null
            _state.value = ConnectionState.Error
            if (!intentionalDisconnect.get()) scheduleReconnect()
        }
    }

    private fun handleIncoming(ws: WebSocket, raw: String) {
        val (type, payload) = MessageSerializer.parseMessage(raw) ?: return
        when (type) {
            "session.ack" -> handleSessionAck(payload)
            "heartbeat.ping" -> ws.send(EventEnvelopeBuilder.buildHeartbeatPong())
        }
    }

    private fun handleSessionAck(payload: JSONObject) {
        val result = payload.optString("result")
        if (result == "accepted") {
            currentSessionId = payload.optString("sessionId").takeIf { it.isNotEmpty() }
            reconnectAttempt.set(0)
            _state.value = ConnectionState.Connected
            currentSessionId?.let { onSessionEstablished(it) }
            drainQueue()
        } else {
            val errorCode = payload.optString("errorCode")
            _state.value = ConnectionState.Error
            onAuthFailure(errorCode)
            if (errorCode in listOf("INVALID_PAIRING_TOKEN", "EXPIRED_PAIRING_TOKEN", "PAIRING_NOT_ENABLED")) {
                intentionalDisconnect.set(true)
            }
        }
    }

    private fun drainQueue() {
        while (outboundQueue.isNotEmpty()) {
            val msg = outboundQueue.poll() ?: break
            webSocket?.send(msg)
        }
    }

    private fun scheduleReconnect() {
        if (intentionalDisconnect.get()) return
        val attempt = reconnectAttempt.get()
        if (config.maxReconnectAttempts > 0 && attempt >= config.maxReconnectAttempts) {
            _state.value = ConnectionState.Error
            return
        }
        reconnectAttempt.incrementAndGet()
        _state.value = ConnectionState.Reconnecting
        val base = (config.initialReconnectDelayMs * 2.0.pow(attempt.toDouble())).toLong()
        val capped = min(base, config.maxReconnectDelayMs)
        val jitter = Random.nextLong(0, 500)
        val delay = capped + jitter
        scope.launch {
            delay(delay)
            if (!intentionalDisconnect.get()) doConnect()
        }
    }

    fun dispose() {
        disconnect()
        scope.cancel()
        okHttpClient.dispatcher.executorService.shutdown()
    }

    private fun buildOkHttpClient(): OkHttpClient {
        if (!config.enableTls) return OkHttpClient.Builder().build()

        val fp = config.trustedCertificateFingerprint
            ?: throw IllegalArgumentException(
                "trustedCertificateFingerprint is required when enableTls=true"
            )

        val trustManager = FingerprintTrustManager(fp)
        val sslContext = SSLContext.getInstance("TLS")
        sslContext.init(null, arrayOf(trustManager), SecureRandom())

        return OkHttpClient.Builder()
            .sslSocketFactory(sslContext.socketFactory, trustManager)
            // Hostname verification bypassed intentionally: we connect by IP address,
            // and security is provided by SHA-256 certificate fingerprint pinning above.
            .hostnameVerifier { _, _ -> true }
            .build()
    }

    private fun androidOsVersion(): String = "Android ${android.os.Build.VERSION.RELEASE} (SDK ${android.os.Build.VERSION.SDK_INT})"
    private fun androidDeviceModel(): String = "${android.os.Build.MANUFACTURER} ${android.os.Build.MODEL}"
}
