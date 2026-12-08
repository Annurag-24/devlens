import SwiftUI
import DevLens

struct NetworkDemoView: View {
    @State private var lastResult = ""

    private lazy var session: URLSession = {
        let delegate = DevLens.shared.makeURLSessionDelegate()
        return URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
    }()

    var body: some View {
        NavigationView {
            List {
                if !lastResult.isEmpty {
                    Section("Last Result") {
                        Text(lastResult).font(.caption)
                    }
                }
                Section("Requests") {
                    Button("GET 200") {
                        sendRequest(url: URL(string: "https://httpbin.org/get")!, label: "GET 200")
                    }
                    Button("GET 404") {
                        sendRequest(url: URL(string: "https://httpbin.org/status/404")!, label: "GET 404")
                    }
                    Button("POST with JSON") {
                        var req = URLRequest(url: URL(string: "https://httpbin.org/post")!)
                        req.httpMethod = "POST"
                        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                        req.httpBody = #"{"demo": true}"#.data(using: .utf8)
                        sendRequest(request: req, label: "POST")
                    }
                    Button("Correlated GET") {
                        DevLens.shared.withCorrelation("corr-network-001") {
                            sendRequest(url: URL(string: "https://httpbin.org/get?correlated=1")!, label: "Correlated")
                        }
                    }
                }
            }
            .navigationTitle("Network Demo")
        }
    }

    private func sendRequest(url: URL, label: String) {
        sendRequest(request: URLRequest(url: url), label: label)
    }

    private func sendRequest(request: URLRequest, label: String) {
        let delegate = DevLens.shared.makeURLSessionDelegate()
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        let task = session.dataTask(with: request) { _, response, error in
            DispatchQueue.main.async {
                if let error {
                    lastResult = "\(label): Error - \(error.localizedDescription)"
                } else if let http = response as? HTTPURLResponse {
                    lastResult = "\(label): HTTP \(http.statusCode)"
                }
            }
        }
        delegate.captureRequest(request, taskId: task.taskIdentifier)
        task.resume()
    }
}
