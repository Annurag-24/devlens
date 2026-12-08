import Foundation

/// Opt-in URLSession delegate wrapper for network capture. No swizzling.
/// Wrap your existing URLSessionDelegate or use standalone.
public final class DevLensURLSessionDelegate: NSObject, URLSessionDataDelegate {

    private let wrapped: (URLSessionDelegate & URLSessionDataDelegate)?
    private var requestTimestamps: [Int: Date] = [:]
    private var requestIds: [Int: String] = [:]
    private let lock = NSLock()

    private let getSessionId: () -> String?
    private let getDeviceId: () -> String
    private let getAppVersion: () -> String
    private let getCorrelationId: () -> String?
    private let onEvent: (String) -> Void
    private let captureRequestBodies: Bool
    private let captureResponseBodies: Bool
    private let maxBodyBytes: Int

    public init(
        wrapping delegate: (URLSessionDelegate & URLSessionDataDelegate)? = nil,
        getSessionId: @escaping () -> String?,
        getDeviceId: @escaping () -> String,
        getAppVersion: @escaping () -> String,
        getCorrelationId: @escaping () -> String?,
        onEvent: @escaping (String) -> Void,
        captureRequestBodies: Bool = true,
        captureResponseBodies: Bool = true,
        maxBodyBytes: Int = 10_240
    ) {
        self.wrapped = delegate
        self.getSessionId = getSessionId
        self.getDeviceId = getDeviceId
        self.getAppVersion = getAppVersion
        self.getCorrelationId = getCorrelationId
        self.onEvent = onEvent
        self.captureRequestBodies = captureRequestBodies
        self.captureResponseBodies = captureResponseBodies
        self.maxBodyBytes = maxBodyBytes
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        wrapped?.urlSession?(session, task: task, didSendBodyData: bytesSent, totalBytesSent: totalBytesSent, totalBytesExpectedToSend: totalBytesExpectedToSend)
    }

    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        wrapped?.urlSession?(session, dataTask: dataTask, didReceive: data)

        guard let sid = getSessionId(), let request = dataTask.originalRequest else { return }
        let taskId = dataTask.taskIdentifier

        lock.lock()
        let requestId = requestIds[taskId] ?? UUID().uuidString
        requestIds[taskId] = requestId
        let requestTimestamp = requestTimestamps[taskId] ?? Date()
        lock.unlock()

        if let response = dataTask.response as? HTTPURLResponse {
            let event = NetworkEventBuilder.buildResponseReceived(
                sessionId: sid,
                deviceId: getDeviceId(),
                requestId: requestId,
                response: response,
                data: data,
                requestTimestamp: requestTimestamp,
                appVersion: getAppVersion(),
                correlationId: getCorrelationId(),
                maxBodyBytes: maxBodyBytes,
                captureBody: captureResponseBodies
            )
            onEvent(event)
        }

        lock.lock()
        requestIds.removeValue(forKey: taskId)
        requestTimestamps.removeValue(forKey: taskId)
        lock.unlock()

        _ = request
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        wrapped?.urlSession?(session, task: task, willPerformHTTPRedirection: response, newRequest: request, completionHandler: completionHandler) ?? completionHandler(request)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        wrapped?.urlSession?(session, task: task, didCompleteWithError: error)

        guard let sid = getSessionId(), let request = task.originalRequest else { return }
        let taskId = task.taskIdentifier

        lock.lock()
        let requestId = requestIds[taskId] ?? UUID().uuidString
        let requestTimestamp = requestTimestamps[taskId] ?? Date()
        requestIds.removeValue(forKey: taskId)
        requestTimestamps.removeValue(forKey: taskId)
        lock.unlock()

        if let err = error {
            let event = NetworkEventBuilder.buildRequestFailed(
                sessionId: sid,
                deviceId: getDeviceId(),
                requestId: requestId,
                error: err,
                requestTimestamp: requestTimestamp,
                correlationId: getCorrelationId()
            )
            onEvent(event)
        }

        _ = request
    }

    func captureRequest(_ request: URLRequest, taskId: Int) {
        guard let sid = getSessionId() else { return }

        lock.lock()
        let requestId = UUID().uuidString
        requestIds[taskId] = requestId
        requestTimestamps[taskId] = Date()
        lock.unlock()

        let event = NetworkEventBuilder.buildRequestStarted(
            sessionId: sid,
            deviceId: getDeviceId(),
            requestId: requestId,
            request: request,
            appVersion: getAppVersion(),
            correlationId: getCorrelationId(),
            maxBodyBytes: maxBodyBytes,
            captureBody: captureRequestBodies
        )
        onEvent(event)
    }
}
