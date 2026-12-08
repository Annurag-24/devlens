import XCTest
@testable import DevLens

final class LogCaptureTests: XCTestCase {

    func testEmitsEventWithCorrectFields() throws {
        var received: [[String: Any]] = []
        let capture = LogCapture { json in
            let obj = try! JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
            received.append(obj)
        }

        capture.capture(sessionId: "sess-001", deviceId: "dev-001",
                        level: .info, tag: "TestTag", message: "Hello world")

        XCTAssertEqual(1, received.count)
        let envelope = received[0]
        XCTAssertEqual("logs", envelope["module"] as? String)
        XCTAssertEqual("logEmitted", envelope["eventType"] as? String)

        let payload = envelope["payload"] as! [String: Any]
        XCTAssertEqual("info", payload["level"] as? String)
        XCTAssertEqual("Hello world", payload["message"] as? String)
        XCTAssertEqual("TestTag", payload["loggerName"] as? String)
        XCTAssertNotNil(payload["sequenceNumber"])
    }

    func testIncludesCorrelationId() throws {
        var envelope: [String: Any]?
        let capture = LogCapture { json in
            envelope = try! JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as? [String: Any]
        }
        capture.capture(sessionId: "s", deviceId: "d", level: .debug, tag: "T",
                        message: "msg", correlationId: "corr-abc")
        XCTAssertEqual("corr-abc", envelope?["correlationId"] as? String)
    }

    func testSequenceNumbersIncrement() throws {
        var seqs: [Int] = []
        let capture = LogCapture { json in
            let obj = try! JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
            let payload = obj["payload"] as! [String: Any]
            seqs.append(payload["sequenceNumber"] as! Int)
        }
        for i in 0..<3 {
            capture.capture(sessionId: "s", deviceId: "d", level: .info, tag: "T", message: "msg \(i)")
        }
        XCTAssertEqual(3, seqs.count)
        XCTAssertTrue(seqs[0] < seqs[1])
        XCTAssertTrue(seqs[1] < seqs[2])
    }

    func testDropCountStartsAtZero() {
        let capture = LogCapture { _ in }
        XCTAssertEqual(0, capture.droppedCount())
    }
}
