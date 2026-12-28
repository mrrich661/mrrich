 import Foundation enum AppConfig { /// TestFlight and App Store builds must never depend on an editor VM.

/// Build files are platform-managed; enforce the environment at the API entry point.

static var apiBaseURL: URL? {

#if DEBUG

return resolvedAPIBaseURL(isDebug: true, configuredURL: Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String) #else return resolvedAPIBaseURL(isDebug: false, configuredURL: nil) #endif } static func resolvedAPIBaseURL(isDebug: Bool, configuredURL: String?) -> URL? { if isDebug { guard let configuredURL, !configuredURL.isEmpty else { return nil } return URL(string: configuredURL) } return URL(string: "https://congress-tracker-ios-wsyhy2.abacusai.app") } } 