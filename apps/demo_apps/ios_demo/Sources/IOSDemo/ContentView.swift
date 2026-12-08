import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ConnectionView()
                .tabItem { Label("Connection", systemImage: "wifi") }
            LogDemoView()
                .tabItem { Label("Logs", systemImage: "doc.text") }
            NetworkDemoView()
                .tabItem { Label("Network", systemImage: "network") }
            TimelineView()
                .tabItem { Label("Timeline", systemImage: "timeline.selection") }
        }
    }
}
