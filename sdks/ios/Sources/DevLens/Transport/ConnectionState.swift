import Foundation

public enum ConnectionState {
    case disconnected
    case connecting
    case handshaking
    case connected(sessionId: String)
    case reconnecting(attempt: Int)
    case error(String)
}
