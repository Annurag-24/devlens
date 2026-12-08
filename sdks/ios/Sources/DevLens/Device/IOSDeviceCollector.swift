import Foundation
#if canImport(UIKit)
import UIKit
#endif

struct AppInfo {
    let appId: String
    let appName: String
    let appVersion: String
    let buildNumber: String
    let osVersion: String
    let deviceModel: String
}

enum IOSDeviceCollector {

    static func appInfo(config: DevLensConfig) -> AppInfo {
        let bundle = Bundle.main
        let appId = config.appId.isEmpty ? (bundle.bundleIdentifier ?? "unknown") : config.appId
        let appName = config.appName.isEmpty ? (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Unknown") : config.appName
        let appVersion = config.appVersion.isEmpty ? (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0") : config.appVersion
        let buildNumber = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"

        let osVersion: String
        let deviceModel: String

        #if canImport(UIKit)
        osVersion = "iOS \(UIDevice.current.systemVersion)"
        deviceModel = Self.modelIdentifier()
        #else
        osVersion = "iOS Unknown"
        deviceModel = "Unknown"
        #endif

        return AppInfo(
            appId: appId,
            appName: appName,
            appVersion: appVersion,
            buildNumber: buildNumber,
            osVersion: osVersion,
            deviceModel: deviceModel
        )
    }

    static func buildDeviceInfoPayload(appInfo: AppInfo) -> [String: Any] {
        var payload: [String: Any] = [
            "appId": appInfo.appId,
            "appName": appInfo.appName,
            "appVersion": appInfo.appVersion,
            "buildNumber": appInfo.buildNumber,
            "platform": "ios",
            "osVersion": appInfo.osVersion,
            "deviceModel": appInfo.deviceModel,
            "locale": Locale.current.identifier,
            "timezone": timezoneOffset(),
            "isDebugBuild": isDebugBuild(),
        ]

        #if canImport(UIKit)
        let screen = UIScreen.main
        payload["screenWidth"] = Int(screen.bounds.width * screen.scale)
        payload["screenHeight"] = Int(screen.bounds.height * screen.scale)
        payload["screenDensity"] = screen.scale
        #endif

        return payload
    }

    private static func modelIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce("") { id, element in
            guard let value = element.value as? Int8, value != 0 else { return id }
            return id + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }

    private static func timezoneOffset() -> String {
        let tz = TimeZone.current
        let seconds = tz.secondsFromGMT()
        let hours = seconds / 3600
        let minutes = abs(seconds / 60) % 60
        return String(format: "UTC%+03d:%02d", hours, minutes)
    }

    private static func isDebugBuild() -> Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
}
