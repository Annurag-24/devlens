import Foundation

enum EventEnvelopeBuilder {

    static let sdkVersion = "0.1.0"
    static let protocolVersion = "1.0.0"

    private static let timestampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        return f
    }()

    static func formatTimestamp(_ date: Date = Date()) -> String {
        timestampFormatter.string(from: date)
    }

    static func build(
        sessionId: String,
        deviceId: String,
        module: String,
        eventType: String,
        payload: [String: Any],
        correlationId: String? = nil,
        timestamp: Date = Date()
    ) -> String {
        var envelope: [String: Any] = [
            "protocolVersion": protocolVersion,
            "sessionId": sessionId,
            "deviceId": deviceId,
            "eventId": UUID().uuidString,
            "module": module,
            "eventType": eventType,
            "timestamp": formatTimestamp(timestamp),
            "payload": payload,
        ]
        if let cid = correlationId {
            envelope["correlationId"] = cid
        }
        let data = try! JSONSerialization.data(withJSONObject: envelope)
        return String(data: data, encoding: .utf8)!
    }

    static func buildSessionHello(
        deviceId: String,
        appId: String,
        appName: String,
        appVersion: String,
        platform: String = "ios",
        osVersion: String,
        deviceModel: String,
        pairingToken: String,
        sessionRequestId: String
    ) -> String {
        let payload: [String: Any] = [
            "protocolVersion": protocolVersion,
            "sdkVersion": sdkVersion,
            "deviceId": deviceId,
            "appId": appId,
            "appName": appName,
            "appVersion": appVersion,
            "platform": platform,
            "osVersion": osVersion,
            "deviceModel": deviceModel,
            "sessionRequestId": sessionRequestId,
            "pairingToken": pairingToken,
            "capabilities": ["network", "logs"],
        ]
        let envelope: [String: Any] = [
            "type": "session.hello",
            "payload": payload,
        ]
        let data = try! JSONSerialization.data(withJSONObject: envelope)
        return String(data: data, encoding: .utf8)!
    }

    static func buildHeartbeatPong(pingId: String) -> String {
        let envelope: [String: Any] = [
            "type": "heartbeat.pong",
            "payload": ["pingId": pingId],
        ]
        let data = try! JSONSerialization.data(withJSONObject: envelope)
        return String(data: data, encoding: .utf8)!
    }
}
