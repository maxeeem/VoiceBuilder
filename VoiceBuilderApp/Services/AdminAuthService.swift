import Foundation
import LocalAuthentication

enum AdminAuthError: Error, LocalizedError {
    case unavailable
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Biometric or passcode authentication is not available."
        case .failed(let message):
            return message
        }
    }
}

struct AdminAuthService {
    func unlock(reason: String = "Unlock admin mode") async throws {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            throw AdminAuthError.unavailable
        }

        do {
            let ok = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            if !ok {
                throw AdminAuthError.failed("Authentication was cancelled.")
            }
        } catch {
            throw AdminAuthError.failed(error.localizedDescription)
        }
    }
}
