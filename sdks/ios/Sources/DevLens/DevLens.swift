import Foundation

/// Main public entry point for the DevLens iOS SDK.
public final class DevLens {

    public static let shared = DevLens()

    private var transport: IOSTransportClient?
    private var logCapture: LogCapture?
    private var performanceMonitor: IOSPerformanceMonitor?
    private var customCapture: CustomEventCapture?
    private var deviceId: String = ""
    private var config: DevLensConfig?
    private var initialized = false
    private let lock = NSLock()

    private let correlationStack = ThreadLocal<NSString>()

    public var activeCorrelationId: String? { correlationStack.value as String? }

    private init() {}

    #if DEBUG
    public func initialize(config: DevLensConfig) {
        lock.lock()
        defer { lock.unlock() }
        guard !initialized else { return }

        self.config = config
        self.deviceId = DeviceIdManager.getOrCreate()

        let appInfo = IOSDeviceCollector.appInfo(config: config)
        var resolvedConfig = config
        if resolvedConfig.appId.isEmpty { resolvedConfig.appId = appInfo.appId }
        if resolvedConfig.appName.isEmpty { resolvedConfig.appName = appInfo.appName }
        if resolvedConfig.appVersion.isEmpty { resolvedConfig.appVersion = appInfo.appVersion }

        let transport = IOSTransportClient(
            config: resolvedConfig,
            deviceId: deviceId,
            onSessionEstablished: { [weak self] sid in
                guard let self else { return }
                if resolvedConfig.enableDeviceMetadata {
                    self.collectDeviceInfo(sessionId: sid)
                }
            },
            onAuthFailure: { code in
                // Not logging the token value — only the error code
                print("[DevLens] Auth failure: \(code)")
            }
        )
        self.transport = transport

        customCapture = CustomEventCapture(
            transport: transport,
            deviceId: deviceId,
            sdkVersion: resolvedConfig.appVersion,
            getSessionId: { [weak self] in self?.transport?.sessionId }
        )

        logCapture = LogCapture(onEvent: { [weak transport] event in
            transport?.sendEvent(event)
        })

        if resolvedConfig.enablePerformanceCapture {
            performanceMonitor = IOSPerformanceMonitor(
                sessionId: { [weak transport] in transport?.sessionId },
                deviceId: { [weak self] in self?.deviceId ?? "" },
                onEvent: { [weak transport] event in transport?.sendEvent(event) }
            )
        }

        initialized = true
    }
    #else
    public func initialize(config: DevLensConfig) {
        // No-op in release builds for safety
    }
    #endif

    public func startSession() {
        transport?.connect()
        performanceMonitor?.start()
    }

    public func log(
        level: DevLensLogLevel,
        tag: String,
        message: String,
        context: [String: Any] = [:],
        error: Error? = nil
    ) {
        guard let sid = transport?.sessionId else { return }
        logCapture?.capture(
            sessionId: sid,
            deviceId: deviceId,
            level: level,
            tag: tag,
            message: message,
            context: context,
            error: error,
            correlationId: activeCorrelationId
        )
    }

    public func makeURLSessionDelegate(
        wrapping delegate: (URLSessionDelegate & URLSessionDataDelegate)? = nil
    ) -> DevLensURLSessionDelegate {
        guard let cfg = config else {
            fatalError("DevLens not initialized")
        }
        return DevLensURLSessionDelegate(
            wrapping: delegate,
            getSessionId: { [weak self] in self?.transport?.sessionId },
            getDeviceId: { [weak self] in self?.deviceId ?? "" },
            getAppVersion: { cfg.appVersion },
            getCorrelationId: { [weak self] in self?.activeCorrelationId },
            onEvent: { [weak self] event in self?.transport?.sendEvent(event) },
            captureRequestBodies: cfg.captureRequestBodies,
            captureResponseBodies: cfg.captureResponseBodies,
            maxBodyBytes: cfg.maxBodyBytes
        )
    }

    public func withCorrelation<T>(_ correlationId: String, _ block: () throws -> T) rethrows -> T {
        let previous = correlationStack.value
        correlationStack.value = correlationId as NSString
        defer { correlationStack.value = previous }
        return try block()
    }

    public func track(
        _ eventName: String,
        category: String? = nil,
        description: String? = nil,
        attributes: [String: Any?] = [:]
    ) {
        guard let capture = customCapture else { return }
        let redacted = CustomEventCapture.redactAttributes(attributes)
        capture.track(eventName, category: category, description: description,
                      attributes: redacted, correlationId: activeCorrelationId)
    }

    public func breadcrumb(
        _ message: String,
        category: String? = nil,
        data: [String: Any?] = [:]
    ) {
        guard let capture = customCapture else { return }
        let redacted = CustomEventCapture.redactAttributes(data)
        capture.breadcrumb(message, category: category, data: redacted,
                           correlationId: activeCorrelationId)
    }

    public func dispose() {
        performanceMonitor?.stop()
        transport?.dispose()
        customCapture = nil
        initialized = false
    }

    private func collectDeviceInfo(sessionId: String) {
        guard let cfg = config else { return }
        let appInfo = IOSDeviceCollector.appInfo(config: cfg)
        let payload = IOSDeviceCollector.buildDeviceInfoPayload(appInfo: appInfo)
        let event = EventEnvelopeBuilder.build(
            sessionId: sessionId,
            deviceId: deviceId,
            module: "device",
            eventType: "device.info",
            payload: payload
        )
        transport?.sendEvent(event)
    }
}

final class ThreadLocal<T> {
    private let key = "com.devlens.threadlocal.\(UUID().uuidString)"

    var value: T? {
        get { Thread.current.threadDictionary[key] as? T }
        set {
            if let v = newValue {
                Thread.current.threadDictionary[key] = v
            } else {
                Thread.current.threadDictionary.removeObject(forKey: key)
            }
        }
    }
}
