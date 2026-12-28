 #if targetEnvironment(simulator) import Foundation import os.log /// Simulator-only integration checks use the same Session and generated API as the forms.

/// No credentials are persisted or logged; the temporary account is deleted afterwards.

enum AuthRegressionChecks {

private enum CheckError: Error { case failed }

@MainActor

static func run() async {

let log = Logger(subsystem: "com.michaelrichardi.followcongress", category: "auth-check") let previousToken = APIClient.shared.authToken var testToken: String?

let session = Session()

do {

guard AuthInput.normalizedEmail(" Person@Example.COM \n") == "person@example.com", AuthErrorMessage.message(for: APIError.http(status: 409, message: "Email already registered")) == "Em ail already registered", AuthErrorMessage.message(for: APIError.http(status: 404, message: nil)).contains("HTTP 404") else { throw CheckError.failed 26 / 316 swift_space/Sources/App/AuthRegressionChecks.swift } let preview = "https://5a8cad2e7.na116.preview.abacusai.app" guard AppConfig.resolvedAPIBaseURL(isDebug: false, configuredURL: preview)?.absoluteString == "https://cong ress-tracker-ios-wsyhy2.abacusai.app", AppConfig.resolvedAPIBaseURL(isDebug: false, configuredURL: nil)?.absoluteString == "https://congress -tracker-ios-wsyhy2.abacusai.app", AppConfig.resolvedAPIBaseURL(isDebug: true, configuredURL: preview)?.absoluteString == preview else { throw CheckError.failed } log.notice("PASS routing policy: Release ignores preview/missing configuration; Debug preserves configured preview URL") let email = "auth-check-\(UUID().uuidString.lowercased())@example.com" let password = UUID().uuidString + "#9" try await session.signup(name: " Auth check ", email: " \(email.uppercased())\n", password: password) testToken = APIClient.shared.authToken guard session.user?.email == email, testToken != nil else { throw CheckError.failed } log.notice("PASS signup with uppercase/spaces; normalized response and token decoded") do { try await session.signup(name: "Auth check", email: email, password: password) throw CheckError.failed } catch APIError.http(let status, let message) where status == 409 { guard message == "Email already registered", AuthErrorMessage.message(for: APIError.http(status: status, message: message)) == message else { throw CheckError.failed } log.notice("PASS duplicate account HTTP 409 and server message preserved") } session.logout() try await session.login(email: " \(email.uppercased()) ", password: password) let response = try await APIClient.shared.me() guard response.user.id == session.user?.id else { throw CheckError.failed } log.notice("PASS normalized login and authenticated /api/auth/me") try await session.deleteAccount() testToken = nil log.notice("PASS temporary account deleted; auth regression checks complete") } catch { log.error("FAIL auth regression checks: \(AuthErrorMessage.message(for: error), privacy: .public)") if let testToken { APIClient.shared.authToken = testToken do { _ = try await APIClient.shared.deleteAccount() } catch { log.error("Temporary auth-check account cleanup failed") } } } APIClient.shared.authToken = previousToken } } #endif 