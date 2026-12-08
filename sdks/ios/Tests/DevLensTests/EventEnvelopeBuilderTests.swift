import XCTest
@testable import DevLens

final class EventEnvelopeBuilderTests: XCTestCase {

    func testTimestampFormatEpoch() throws {
        let epoch = Date(timeIntervalSince1970: 0)
        let ts = EventEnvelopeBuilder.formatTimestamp(epoch)
        XCTAssertEqual("1970-01-01T00:00:00.000Z", ts)
    }

    func testTimestampHasMilliseconds() {
        let date = Date(timeIntervalSince1970: 1_000_000.123)
        let ts = EventEnvelopeBuilder.formatTimestamp(date)
        // Should end with .XXX Z
        XCTAssertTrue(ts.hasSuffix("Z"))
        XCTAssertTrue(ts.contains("."))
        // milliseconds portion must be 3 digits
        let parts = ts.split(separator: ".")
        XCTAssertEqual(parts.count, 2)
        let msPart = String(parts[1].prefix(3))
        XCTAssertEqual(msPart.count, 3)
    }

    func testOmitsCorrelationIdWhenNil() throws {
        let json = EventEnvelopeBuilder.build(
            sessionId: "s", deviceId: "d", module: "logs",
            eventType: "logEmitted", payload: [:]
        )
        let obj = try JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
        XCTAssertNil(obj["correlationId"])
    }

    func testIncludesCorrelationIdWhenSet() throws {
        let json = EventEnvelopeBuilder.build(
            sessionId: "s", deviceId: "d", module: "logs",
            eventType: "logEmitted", payload: [:], correlationId: "corr-123"
        )
        let obj = try JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
        XCTAssertEqual("corr-123", obj["correlationId"] as? String)
    }

    func testRequiredFields() throws {
        let json = EventEnvelopeBuilder.build(
            sessionId: "sess-001", deviceId: "dev-001",
            module: "network", eventType: "network.request.started",
            payload: ["foo": "bar"]
        )
        let obj = try JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
        XCTAssertEqual("1.0.0", obj["protocolVersion"] as? String)
        XCTAssertEqual("sess-001", obj["sessionId"] as? String)
        XCTAssertEqual("dev-001", obj["deviceId"] as? String)
        XCTAssertEqual("network", obj["module"] as? String)
        XCTAssertEqual("network.request.started", obj["eventType"] as? String)
        XCTAssertNotNil(obj["eventId"])
        XCTAssertNotNil(obj["timestamp"])
        let payload = obj["payload"] as! [String: Any]
        XCTAssertEqual("bar", payload["foo"] as? String)
    }

    func testSessionHelloStructure() throws {
        let json = EventEnvelopeBuilder.buildSessionHello(
            deviceId: "dev-001",
            appId: "com.example.app",
            appName: "TestApp",
            appVersion: "1.0.0",
            osVersion: "iOS 17.0",
            deviceModel: "iPhone15,2",
            pairingToken: "tok-abc",
            sessionRequestId: "req-001"
        )
        let obj = try JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
        XCTAssertEqual("session.hello", obj["type"] as? String)
        let payload = obj["payload"] as! [String: Any]
        XCTAssertEqual("1.0.0", payload["protocolVersion"] as? String)
        XCTAssertEqual("0.1.0", payload["sdkVersion"] as? String)
        XCTAssertEqual("ios", payload["platform"] as? String)
        XCTAssertEqual("tok-abc", payload["pairingToken"] as? String)
        let caps = payload["capabilities"] as! [String]
        XCTAssertTrue(caps.contains("network"))
        XCTAssertTrue(caps.contains("logs"))
    }

    func testModuleValues() throws {
        for module in ["network", "logs", "device", "performance"] {
            let json = EventEnvelopeBuilder.build(
                sessionId: "s", deviceId: "d", module: module,
                eventType: "test", payload: [:]
            )
            let obj = try JSONSerialization.jsonObject(with: json.data(using: .utf8)!) as! [String: Any]
            XCTAssertEqual(module, obj["module"] as? String)
        }
    }
}
