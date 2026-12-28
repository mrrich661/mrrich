 import Foundation enum AuthInput { static func normalizedEmail(_ email: String) -> String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() } } enum AuthErrorMessage { static func message(for error: Error) -> String { if let apiError = error as? APIError { switch apiError { case .http(let status, let message):

if let message, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return message } return "The server could not complete the request (HTTP \(status)). Please try again." case .noBaseURL:

return "The app's server address is not configured. Please contact support." case .invalidURL:

return "The app's server address is invalid. Please contact support." case .decoding:

return "The server returned an unexpected response. If you just created an account, try signing in befo re creating it again." } } if let networkError = error as? URLError { switch networkError.code { case .notConnectedToInternet, .networkConnectionLost:

return "Your internet connection is unavailable. Reconnect and try again." case .timedOut:

return "The server took too long to respond. Please try again." default:

return networkError.localizedDescription

}

}

return error.localizedDescription

}

}

