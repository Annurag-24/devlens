import Foundation

final class CustomEventCapture {
    private let transport: IOSTransportClient
    private let deviceId: String
    private let sdkVersion: String
    private let getSessionId: () -> String?

    private static let sensitiveKeys: [String] = [
        "password", "token", "secret", "key", "auth", "credential",
        "api_key", "apikey", "private", "ssn", "card", "cvv", "pin"
    ]

    init(
        transport: IOSTransportClient,
        deviceId: String,
        sdkVersion: String,
        getSessionId: @escaping () -> String?
    ) {
        self.transport = transport
        self.deviceId = deviceId
        self.sdkVersion = sdkVersion
        self.getSessionId = getSessionId
    }

    func track(
        _ eventName: String,
        category: String?,
        description: String?,
        attributes: [String: Any?],
        correlationId: String?
    ) {
        guard let sessionId = getSessionId() else { return }
        let data = CustomEventData(
            eventId: UUID().uuidString,
            eventName: eventName,
            eventType: "track",
            category: category,
            description: description.map { String($0.prefix(1000)) },
            attributes: CustomEventCapture.redactAttributes(attributes),
            correlationId: correlationId,
            sdkVersion: sdkVersion,
            timestamp: Date()
        )
        send(data, sessionId: sessionId)
    }

    func breadcrumb(
        _ message: String,
        category: String?,
        data: [String: Any?],
        correlationId: String?
    ) {
        guard let sessionId = getSessionId() else { return }
        let eventData = CustomEventData(
            eventId: UUID().uuidString,
            eventName: message,
            eventType: "breadcrumb",
            category: category,
            description: nil,
            attributes: CustomEventCapture.redactAttributes(data),
            correlationId: correlationId,
            sdkVersion: sdkVersion,
            timestamp: Date()
        )
        send(eventData, sessionId: sessionId)
    }

    static func redactAttributes(_ attrs: [String: Any?]) -> [String: Any?] {
        return Dictionary(uniqueKeysWithValues: attrs.map { key, value -> (String, Any?) in
            let lower = key.lowercased()
            let isSensitive = sensitiveKeys.contains(where: { lower.contains($0) })
            return (key, isSensitive ? "[REDACTED]" : value)
        })
    }

    private func send(_ data: CustomEventData, sessionId: String) {
        let envelope = EventEnvelopeBuilder.build(
            sessionId: sessionId,
            deviceId: deviceId,
            module: "custom",
            eventType: "custom.\(data.eventType)",
            payload: data.toPayload()
        )
        transport.sendEvent(envelope)
    }
}
