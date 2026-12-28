 import Foundation import Observation import os.log @Observable class Session { var user: UserDto?

var isLoading = true

var isAuthenticated: Bool { user != nil }

var errorMessage: String?

func checkAuth() async {

isLoading = true

defer { isLoading = false }

guard APIClient.shared.authToken != nil else {

user = nil

return

}

do {

let response = try await APIClient.shared.me()

user = response.user

} catch {

APIClient.shared.authToken = nil

user = nil

}

}

private let authLog = Logger(subsystem: "com.michaelrichardi.followcongress", category: "auth") private func logFailure(_ error: Error, path: String) { let status: Int if case APIError.http(let code, _) = error { status = code } else { status = (error as NSError).code } authLog.error("Auth request failed path=\(path, privacy: .public) code=\(status) host=\(AppConfig.apiBaseURL?.h ost ?? "unset", privacy: .public)") } @MainActor func login(email: String, password: String) async throws { do { let response = try await APIClient.shared.login(body: LoginDto(email: AuthInput.normalizedEmail(email), pas sword: password)) 42 / 316 swift_space/Sources/Models/Session.swift APIClient.shared.authToken = response.token user = response.user authLog.notice("Login succeeded host=\(AppConfig.apiBaseURL?.host ?? "unset", privacy: .public)") } catch { logFailure(error, path: "/api/auth/login") throw error } } @MainActor func signup(name: String, email: String, password: String) async throws { do { let response = try await APIClient.shared.signup(body: SignupDto(email: AuthInput.normalizedEmail(email), p assword: password, name: name.trimmingCharacters(in: .whitespacesAndNewlines))) APIClient.shared.authToken = response.token user = response.user authLog.notice("Signup succeeded host=\(AppConfig.apiBaseURL?.host ?? "unset", privacy: .public)") } catch { logFailure(error, path: "/api/signup") throw error } } func changePassword(currentPassword: String, newPassword: String) async throws { _ = try await APIClient.shared.changePassword( body: ChangePasswordDto(currentPassword: currentPassword, newPassword: newPassword)) } func requestPasswordReset(email: String) async throws { _ = try await APIClient.shared.forgotPassword(body: ForgotPasswordDto(email: email)) } func resetPassword(email: String, code: String, newPassword: String) async throws { _ = try await APIClient.shared.resetPassword( body: ResetPasswordDto(email: email, code: code, newPassword: newPassword)) } func logout() { APIClient.shared.authToken = nil user = nil } func deleteAccount() async throws { _ = try await APIClient.shared.deleteAccount() APIClient.shared.authToken = nil user = nil } } 