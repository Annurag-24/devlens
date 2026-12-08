import Foundation

final class IOSTransportClient: NSObject, URLSessionWebSocketDelegate {

    private let config: DevLensConfig
    private let deviceId: String
    private let onSessionEstablished: (String) -> Void
    private let onAuthFailure: (String) -> Void

    private var session: URLSession?
    private var task: URLSessionWebSocketTask?
    private var reconnectAttempt = 0
    private var disposed = false
    private var pendingQueue: [String] = []
    private let queueMaxSize = 500
    private let lock = NSLock()

    private(set) var state: ConnectionState = .disconnected {
        didSet { stateHandler?(state) }
    }
    var stateHandler: ((ConnectionState) -> Void)?

    var sessionId: String? {
        if case .connected(let sid) = state { return sid }
        return nil
    }

    init(
        config: DevLensConfig,
        deviceId: String,
        onSessionEstablished: @escaping (String) -> Void,
        onAuthFailure: @escaping (String) -> Void
    ) {
        self.config = config
        self.deviceId = deviceId
        self.onSessionEstablished = onSessionEstablished
        self.onAuthFailure = onAuthFailure
    }

    func connect() {
        guard !disposed else { return }
        state = .connecting
        let urlSession = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        session = urlSession
        task = urlSession.webSocketTask(with: config.wsURL)
        task?.resume()
        receiveLoop()
    }

    // MARK: - TLS Challenge Handler

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        guard config.requiresTls else {
            // Not in TLS mode — use default handling (should not reach here on ws://)
            completionHandler(.performDefaultHandling, nil)
            return
        }

        guard let trustedFp = config.trustedCertificateFingerprint else {
            // No fingerprint configured — REJECT. Never accept unverified.
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        if CertificateFingerprintValidator.validate(serverTrust: serverTrust, against: trustedFp) {
            completionHandler(.useCredential, URLCredential(trust: serverTrust))
        } else {
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }

    func sendEvent(_ json: String) {
        lock.lock()
        defer { lock.unlock() }
        guard sessionId != nil else {
            if pendingQueue.count >= queueMaxSize { pendingQueue.removeFirst() }
            pendingQueue.append(json)
            return
        }
        task?.send(.string(json)) { _ in }
    }

    func dispose() {
        disposed = true
        task?.cancel(with: .goingAway, reason: nil)
        session?.invalidateAndCancel()
    }

    private func receiveLoop() {
        task?.receive { [weak self] result in
            guard let self, !self.disposed else { return }
            switch result {
            case .success(let message):
                if case .string(let text) = message { self.handleMessage(text) }
                self.receiveLoop()
            case .failure:
                self.scheduleReconnect()
            }
        }
    }

    private func handleMessage(_ text: String) {
        guard let (type, payload) = MessageSerializer.parseMessage(text) else { return }
        switch type {
        case "session.ack":
            let result = payload["result"] as? String ?? ""
            if result == "accepted" {
                let sid = payload["sessionId"] as? String ?? UUID().uuidString
                state = .connected(sessionId: sid)
                reconnectAttempt = 0
                flushPendingQueue()
                onSessionEstablished(sid)
            } else {
                let code = payload["errorCode"] as? String ?? "UNKNOWN"
                let permanent = ["UNSUPPORTED_PROTOCOL", "INVALID_PAIRING_TOKEN",
                                 "EXPIRED_PAIRING_TOKEN", "PAIRING_NOT_ENABLED"].contains(code)
                if permanent {
                    disposed = true
                    state = .error(code)
                    onAuthFailure(code)
                } else {
                    scheduleReconnect()
                }
            }
        case "heartbeat.ping":
            let pingId = payload["pingId"] as? String ?? ""
            task?.send(.string(EventEnvelopeBuilder.buildHeartbeatPong(pingId: pingId))) { _ in }
        case "session.bye":
            scheduleReconnect()
        default:
            break
        }
    }

    private func sendSessionHello() {
        let hello = IOSDeviceCollector.appInfo(config: config)
        let json = EventEnvelopeBuilder.buildSessionHello(
            deviceId: deviceId,
            appId: hello.appId,
            appName: hello.appName,
            appVersion: hello.appVersion,
            osVersion: hello.osVersion,
            deviceModel: hello.deviceModel,
            pairingToken: config.pairingToken,
            sessionRequestId: UUID().uuidString
        )
        task?.send(.string(json)) { _ in }
    }

    private func flushPendingQueue() {
        lock.lock()
        let items = pendingQueue
        pendingQueue.removeAll()
        lock.unlock()
        for item in items {
            task?.send(.string(item)) { _ in }
        }
    }

    private func scheduleReconnect() {
        guard !disposed else { return }
        reconnectAttempt += 1
        let base = config.initialReconnectDelay * pow(2.0, Double(reconnectAttempt - 1))
        let capped = min(base, config.maxReconnectDelay)
        let delay = capped + Double.random(in: 0..<0.5)
        state = .reconnecting(attempt: reconnectAttempt)
        DispatchQueue.global().asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.connect()
        }
    }

    // MARK: - URLSessionWebSocketDelegate

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        state = .handshaking
        sendSessionHello()
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        guard !disposed else { return }
        scheduleReconnect()
    }
}
