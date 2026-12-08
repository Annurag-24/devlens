import Foundation

enum MessageSerializer {

    static func parseMessage(_ text: String) -> (type: String, payload: [String: Any])? {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type_ = json["type"] as? String,
              let payload = json["payload"] as? [String: Any]
        else { return nil }
        return (type: type_, payload: payload)
    }

    static func wrapMessage(type: String, payload: [String: Any]) -> String {
        let envelope: [String: Any] = ["type": type, "payload": payload]
        let data = try! JSONSerialization.data(withJSONObject: envelope)
        return String(data: data, encoding: .utf8)!
    }
}
