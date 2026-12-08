import SwiftUI
import DevLens

@main
struct IOSDemoApp: App {
    init() {
        DevLens.shared.initialize(config: DevLensConfig(
            host: "localhost",
            port: 8765,
            pairingToken: ProcessInfo.processInfo.environment["DEVLENS_TOKEN"] ?? "demo-token",
            appName: "DevLens iOS Demo",
            enablePerformanceCapture: true
        ))
        DevLens.shared.startSession()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
