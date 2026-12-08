import Foundation

enum DeviceIdManager {

    private static let key = "com.devlens.deviceId"

    static func getOrCreate() -> String {
        let defaults = UserDefaults.standard
        if let existing = defaults.string(forKey: key), !existing.isEmpty {
            return existing
        }
        let new = UUID().uuidString
        defaults.set(new, forKey: key)
        return new
    }
}
