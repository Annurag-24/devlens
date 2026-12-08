import Foundation

enum LogRedactor {

    static let maxMessageLength = 4096
    static let maxStackTraceLines = 50

    private static let sensitiveKeys: Set<String> = [
        "password", "token", "access_token", "refresh_token", "authorization",
        "cookie", "secret", "api_key", "client_secret", "session_token", "auth", "credential",
    ]

    static func redactContext(_ context: [String: Any]) -> [String: Any] {
        context.mapValues { value in
            context.keys.first { key in
                sensitiveKeys.contains(key.lowercased())
            } != nil ? "[REDACTED]" : value
        }
    }

    static func redactContext(_ context: [String: Any], forKey _: Void = ()) -> [String: Any] {
        var result = [String: Any]()
        for (key, value) in context {
            result[key] = sensitiveKeys.contains(key.lowercased()) ? "[REDACTED]" : value
        }
        return result
    }

    static func truncateMessage(_ message: String) -> String {
        guard message.count > maxMessageLength else { return message }
        return String(message.prefix(maxMessageLength)) + "…"
    }

    static func truncateStackTrace(_ trace: String) -> String {
        let lines = trace.components(separatedBy: "\n")
        guard lines.count > maxStackTraceLines else { return trace }
        let truncated = lines.prefix(maxStackTraceLines)
        return truncated.joined(separator: "\n") + "\n... [\(lines.count - maxStackTraceLines) lines truncated]"
    }
}
