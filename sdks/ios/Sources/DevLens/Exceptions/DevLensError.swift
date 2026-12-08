import Foundation

public enum DevLensError: Error {
    case notInitialized
    case configurationError(String)
    case connectionError(String)
    case authenticationFailed(String)
}
