import Foundation

enum NetworkRedactor {

    private static let sensitiveHeaders: Set<String> = [
        "authorization", "cookie", "set-cookie", "proxy-authorization",
        "www-authenticate", "x-api-key", "x-auth-token", "x-access-token",
        "x-refresh-token", "x-session-token", "x-csrf-token", "x-secret-key",
        "x-client-secret", "api-key",
    ]

    static func redactHeaders(_ headers: [String: String]) -> [String: String] {
        var result = [String: String]()
        for (key, value) in headers {
            result[key] = sensitiveHeaders.contains(key.lowercased()) ? "[REDACTED]" : value
        }
        return result
    }

    static func isBinaryContent(_ contentType: String?) -> Bool {
        guard let ct = contentType?.lowercased() else { return false }
        let binaryTypes = ["image/", "audio/", "video/", "application/octet-stream",
                           "application/zip", "application/pdf"]
        return binaryTypes.contains { ct.hasPrefix($0) }
    }

    static func truncateBody(_ data: Data?, maxBytes: Int) -> (body: String?, truncated: Bool, size: Int) {
        guard let data else { return (nil, false, 0) }
        let size = data.count
        if isBinaryContent(nil) { return (nil, true, size) }
        if size <= maxBytes {
            return (String(data: data, encoding: .utf8), false, size)
        }
        let truncData = data.prefix(maxBytes)
        return (String(data: truncData, encoding: .utf8), true, size)
    }
}
