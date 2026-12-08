import Foundation

public enum DevLensLogLevel: String {
    case verbose = "verbose"
    case debug = "debug"
    case info = "info"
    case warning = "warning"
    case error = "error"
}

final class LogCapture {

    private let onEvent: (String) -> Void
    private let lock = NSLock()
    private var queue: [String] = []
    private let maxQueueSize = 1000
    private var sequenceCounter = 0
    private var droppedCount_ = 0

    init(onEvent: @escaping (String) -> Void) {
        self.onEvent = onEvent
    }

    func droppedCount() -> Int { droppedCount_ }

    func capture(
        sessionId: String,
        deviceId: String,
        level: DevLensLogLevel,
        tag: String,
        message: String,
        context: [String: Any] = [:],
        error: Error? = nil,
        correlationId: String? = nil
    ) {
        let truncatedMsg = LogRedactor.truncateMessage(message)
        let redactedContext = LogRedactor.redactContext(context)

        lock.lock()
        sequenceCounter += 1
        let seq = sequenceCounter
        lock.unlock()

        var payload: [String: Any] = [
            "logId": UUID().uuidString,
            "level": level.rawValue,
            "message": truncatedMsg,
            "loggerName": tag,
            "timestamp": EventEnvelopeBuilder.formatTimestamp(),
            "sequenceNumber": seq,
        ]

        if !redactedContext.isEmpty {
            payload["extra"] = redactedContext
        }

        if let err = error {
            payload["errorMessage"] = LogRedactor.truncateMessage(err.localizedDescription)
            payload["errorStackTrace"] = LogRedactor.truncateStackTrace(
                Thread.callStackSymbols.joined(separator: "\n")
            )
        }

        let json = EventEnvelopeBuilder.build(
            sessionId: sessionId,
            deviceId: deviceId,
            module: "logs",
            eventType: "logEmitted",
            payload: payload,
            correlationId: correlationId
        )

        lock.lock()
        if queue.count >= maxQueueSize {
            queue.removeFirst()
            droppedCount_ += 1
        }
        queue.append(json)
        lock.unlock()

        onEvent(json)
    }
}
