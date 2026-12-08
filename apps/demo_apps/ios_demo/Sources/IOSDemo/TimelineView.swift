import SwiftUI
import DevLens

struct TimelineView: View {
    @State private var lastFlow = ""

    var body: some View {
        NavigationView {
            List {
                if !lastFlow.isEmpty {
                    Section("Last Flow") {
                        Text(lastFlow).font(.caption)
                    }
                }
                Section("Flows") {
                    Button("Run Checkout Flow (success)") {
                        runCheckoutFlow(shouldFail: false)
                    }
                    Button("Run Checkout Flow (failure)", role: .destructive) {
                        runCheckoutFlow(shouldFail: true)
                    }
                }
            }
            .navigationTitle("Timeline Demo")
        }
    }

    private func runCheckoutFlow(shouldFail: Bool) {
        let corrId = "checkout-\(Int(Date().timeIntervalSince1970))"
        DevLens.shared.withCorrelation(corrId) {
            DevLens.shared.log(level: .info, tag: "Checkout", message: "Checkout started",
                context: ["cartId": "cart-123"])

            let delegate = DevLens.shared.makeURLSessionDelegate()
            let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)

            let cartURL = URL(string: "https://httpbin.org/get?cart=123")!
            let cartTask = session.dataTask(with: cartURL) { _, _, _ in
                DevLens.shared.withCorrelation(corrId) {
                    DevLens.shared.log(level: .info, tag: "Checkout", message: "Cart loaded")
                }
            }
            delegate.captureRequest(URLRequest(url: cartURL), taskId: cartTask.taskIdentifier)
            cartTask.resume()

            let statusCode = shouldFail ? 500 : 200
            let payURL = URL(string: "https://httpbin.org/status/\(statusCode)")!
            let payTask = session.dataTask(with: payURL) { _, response, _ in
                DevLens.shared.withCorrelation(corrId) {
                    if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                        DevLens.shared.log(level: .error, tag: "Checkout", message: "Payment failed: \(http.statusCode)",
                            error: NSError(domain: "Checkout", code: http.statusCode,
                                userInfo: [NSLocalizedDescriptionKey: "Payment gateway returned \(http.statusCode)"]))
                    } else {
                        DevLens.shared.log(level: .info, tag: "Checkout", message: "Order confirmed")
                    }
                }
            }
            delegate.captureRequest(URLRequest(url: payURL), taskId: payTask.taskIdentifier)
            payTask.resume()

            DispatchQueue.main.async {
                lastFlow = "\(shouldFail ? "Failure" : "Success") flow started: \(corrId)"
            }
        }
    }
}
