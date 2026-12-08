import Foundation
#if canImport(Darwin)
import Darwin
#endif

final class IOSPerformanceMonitor {

    private let onEvent: (String) -> Void
    private let sessionId: () -> String?
    private let deviceId: () -> String
    private var timer: Timer?
    private let interval: TimeInterval

    init(sessionId: @escaping () -> String?, deviceId: @escaping () -> String, interval: TimeInterval = 2.0, onEvent: @escaping (String) -> Void) {
        self.sessionId = sessionId
        self.deviceId = deviceId
        self.interval = interval
        self.onEvent = onEvent
    }

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.collectAndEmit()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func collectAndEmit() {
        guard let sid = sessionId() else { return }
        let did = deviceId()

        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }

        var payload: [String: Any] = ["timestamp": EventEnvelopeBuilder.formatTimestamp()]

        if result == KERN_SUCCESS {
            payload["memoryUsedBytes"] = info.resident_size
            payload["memoryType"] = "resident"
        }

        let json = EventEnvelopeBuilder.build(
            sessionId: sid,
            deviceId: did,
            module: "performance",
            eventType: "performance.snapshot",
            payload: payload
        )
        onEvent(json)
    }
}
