import SwiftUI
import DevLens

struct ConnectionView: View {
    @State private var statusText = "Disconnected"

    var body: some View {
        NavigationView {
            Form {
                Section("Status") {
                    Text(statusText)
                        .foregroundColor(statusText == "Disconnected" ? .red : .green)
                }
                Section("Actions") {
                    Button("Connect") {
                        DevLens.shared.startSession()
                        statusText = "Connecting..."
                    }
                    Button("Disconnect", role: .destructive) {
                        DevLens.shared.dispose()
                        statusText = "Disconnected"
                    }
                    Button("Refresh Device Info") {
                        // Triggers a device info event
                        statusText = "Device info refreshed"
                    }
                }
            }
            .navigationTitle("Connection")
        }
    }
}
