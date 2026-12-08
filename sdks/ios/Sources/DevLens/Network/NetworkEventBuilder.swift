import Foundation

enum NetworkEventBuilder {

    static func buildRequestStarted(
        sessionId: String,
        deviceId: String,
        requestId: String,
        request: URLRequest,
        appVersion: String,
        correlationId: String?,
        maxBodyBytes: Int,
        captureBody: Bool
    ) -> String {
        let url = request.url
        let headers = (request.allHTTPHeaderFields ?? [:]).mapValues { $0 as String }
        let redacted = NetworkRedactor.redactHeaders(headers)

        var payload: [String: Any] = [
            "requestId": requestId,
            "method": request.httpMethod ?? "GET",
            "url": url?.absoluteString ?? "",
            "scheme": url?.scheme ?? "",
            "host": url?.host ?? "",
            "port": url?.port ?? (url?.scheme == "https" ? 443 : 80),
            "path": url?.path ?? "",
            "queryParameters": parseQuery(url),
            "requestHeaders": redacted,
            "requestTimestamp": EventEnvelopeBuilder.formatTimestamp(),
            "captureAdapter": "urlsession",
            "sdkVersion": EventEnvelopeBuilder.sdkVersion,
            "platform": "ios",
            "appVersion": appVersion,
        ]

        if captureBody, let body = request.httpBody {
            let (bodyStr, truncated, size) = NetworkRedactor.truncateBody(body, maxBytes: maxBodyBytes)
            payload["requestBody"] = bodyStr ?? ""
            payload["requestBodyTruncated"] = truncated
            payload["requestBodySize"] = size
        }

        return EventEnvelopeBuilder.build(
            sessionId: sessionId,
            deviceId: deviceId,
            module: "network",
            eventType: "network.request.started",
            payload: payload,
            correlationId: correlationId
        )
    }

    static func buildResponseReceived(
        sessionId: String,
        deviceId: String,
        requestId: String,
        response: HTTPURLResponse,
        data: Data?,
        requestTimestamp: Date,
        appVersion: String,
        correlationId: String?,
        maxBodyBytes: Int,
        captureBody: Bool
    ) -> String {
        let responseHeaders = response.allHeaderFields.reduce(into: [String: String]()) { result, pair in
            if let key = pair.key as? String, let value = pair.value as? String {
                result[key] = value
            }
        }
        let redacted = NetworkRedactor.redactHeaders(responseHeaders)
        let durationMs = Date().timeIntervalSince(requestTimestamp) * 1000

        var payload: [String: Any] = [
            "requestId": requestId,
            "statusCode": response.statusCode,
            "responseHeaders": redacted,
            "durationMs": Int(durationMs),
            "responseTimestamp": EventEnvelopeBuilder.formatTimestamp(),
        ]

        if captureBody, let body = data {
            let ct = response.value(forHTTPHeaderField: "Content-Type")
            if !NetworkRedactor.isBinaryContent(ct) {
                let (bodyStr, truncated, size) = NetworkRedactor.truncateBody(body, maxBytes: maxBodyBytes)
                payload["responseBody"] = bodyStr ?? ""
                payload["responseBodyTruncated"] = truncated
                payload["responseBodySize"] = size
            }
        }

        return EventEnvelopeBuilder.build(
            sessionId: sessionId,
            deviceId: deviceId,
            module: "network",
            eventType: "network.response.received",
            payload: payload,
            correlationId: correlationId
        )
    }

    static func buildRequestFailed(
        sessionId: String,
        deviceId: String,
        requestId: String,
        error: Error,
        requestTimestamp: Date,
        correlationId: String?
    ) -> String {
        let durationMs = Date().timeIntervalSince(requestTimestamp) * 1000
        let payload: [String: Any] = [
            "requestId": requestId,
            "errorMessage": error.localizedDescription,
            "durationMs": Int(durationMs),
        ]
        return EventEnvelopeBuilder.build(
            sessionId: sessionId,
            deviceId: deviceId,
            module: "network",
            eventType: "network.request.failed",
            payload: payload,
            correlationId: correlationId
        )
    }

    private static func parseQuery(_ url: URL?) -> [String: String] {
        guard let url, let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return [:]
        }
        return (components.queryItems ?? []).reduce(into: [String: String]()) { result, item in
            result[item.name] = item.value ?? ""
        }
    }
}
