import Foundation

struct CustomEventData {
    let eventId: String
    let eventName: String
    let eventType: String
    let category: String?
    let description: String?
    let attributes: [String: Any?]
    let correlationId: String?
    let sdkVersion: String
    let timestamp: Date

    func toPayload() -> [String: Any] {
        let formatter = ISO8601DateFormatter()
        var dict: [String: Any] = [
            "eventId": eventId,
            "eventName": eventName,
            "eventType": eventType,
            "attributes": attributes.compactMapValues { $0 },
            "sdkVersion": sdkVersion,
            "timestamp": formatter.string(from: timestamp),
        ]
        if let cat = category { dict["category"] = cat }
        if let desc = description { dict["description"] = desc }
        if let corr = correlationId { dict["correlationId"] = corr }
        return dict
    }
}
