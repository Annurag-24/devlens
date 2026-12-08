import Foundation

public struct DevLensConfig {
    public let host: String
    public let port: Int
    public let pairingToken: String
    public var appId: String
    public var appName: String
    public var appVersion: String
    public var enableNetworkCapture: Bool
    public var enableLogCapture: Bool
    public var enableDeviceMetadata: Bool
    public var enablePerformanceCapture: Bool
    public var captureRequestBodies: Bool
    public var captureResponseBodies: Bool
    public var maxBodyBytes: Int
    public var initialReconnectDelay: TimeInterval
    public var maxReconnectDelay: TimeInterval
    /// Enable TLS for LAN connections.
    /// Loopback hosts (127.0.0.1, localhost) always use ws:// for local dev.
    public var enableTls: Bool
    /// SHA-256 fingerprint of the trusted server certificate.
    /// Format: "AA:BB:CC:..." (colon-delimited hex, uppercase).
    /// Required when enableTls=true and host is not loopback.
    public var trustedCertificateFingerprint: String?

    public init(
        host: String,
        port: Int = 8765,
        pairingToken: String,
        appId: String = "",
        appName: String = "",
        appVersion: String = "",
        enableNetworkCapture: Bool = true,
        enableLogCapture: Bool = true,
        enableDeviceMetadata: Bool = true,
        enablePerformanceCapture: Bool = false,
        captureRequestBodies: Bool = true,
        captureResponseBodies: Bool = true,
        maxBodyBytes: Int = 10_240,
        initialReconnectDelay: TimeInterval = 1.0,
        maxReconnectDelay: TimeInterval = 32.0,
        enableTls: Bool = false,
        trustedCertificateFingerprint: String? = nil
    ) {
        self.host = host
        self.port = port
        self.pairingToken = pairingToken
        self.appId = appId
        self.appName = appName
        self.appVersion = appVersion
        self.enableNetworkCapture = enableNetworkCapture
        self.enableLogCapture = enableLogCapture
        self.enableDeviceMetadata = enableDeviceMetadata
        self.enablePerformanceCapture = enablePerformanceCapture
        self.captureRequestBodies = captureRequestBodies
        self.captureResponseBodies = captureResponseBodies
        self.maxBodyBytes = maxBodyBytes
        self.initialReconnectDelay = initialReconnectDelay
        self.maxReconnectDelay = maxReconnectDelay
        self.enableTls = enableTls
        self.trustedCertificateFingerprint = trustedCertificateFingerprint
    }

    var isLoopback: Bool {
        host == "127.0.0.1" || host == "localhost" || host == "::1"
    }

    var requiresTls: Bool { enableTls && !isLoopback }

    var wsURL: URL {
        let scheme = requiresTls ? "wss" : "ws"
        return URL(string: "\(scheme)://\(host):\(port)")!
    }
}
