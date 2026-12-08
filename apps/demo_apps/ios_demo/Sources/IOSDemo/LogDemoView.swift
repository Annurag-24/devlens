import SwiftUI
import DevLens

struct LogDemoView: View {
    var body: some View {
        NavigationView {
            List {
                Section("Send Logs") {
                    Button("Send DEBUG") {
                        DevLens.shared.log(level: .debug, tag: "Demo", message: "Debug: user tapped button")
                    }
                    Button("Send INFO with context") {
                        DevLens.shared.log(level: .info, tag: "Demo", message: "Info: screen viewed",
                            context: ["screen": "LogDemoView"])
                    }
                    Button("Send WARNING") {
                        DevLens.shared.log(level: .warning, tag: "Demo", message: "Warning: low memory")
                    }
                    Button("Send ERROR") {
                        DevLens.shared.log(level: .error, tag: "Demo", message: "Error: something failed",
                            error: NSError(domain: "Demo", code: 500, userInfo: [NSLocalizedDescriptionKey: "Demo error"]))
                    }
                }
                Section("Correlation") {
                    Button("Send Correlated Logs") {
                        DevLens.shared.withCorrelation("corr-demo-001") {
                            DevLens.shared.log(level: .info, tag: "Demo", message: "Correlated log 1")
                            DevLens.shared.log(level: .info, tag: "Demo", message: "Correlated log 2")
                        }
                    }
                }
            }
            .navigationTitle("Log Demo")
        }
    }
}
