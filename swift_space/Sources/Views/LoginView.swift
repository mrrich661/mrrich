 import SwiftUI struct LoginView: View { @Environment(Session.self) private var session @State private var email = "" @State private var password = "" @State private var isLoading = false @State private var errorMessage: String?

@FocusState private var emailFocused: Bool

@FocusState private var passwordFocused: Bool

private var isValid: Bool {

AuthInput.normalizedEmail(email).contains("@") && !password.isEmpty } var body: some View { ScrollView { VStack(spacing: Theme.spacing24) { VStack(spacing: Theme.spacing8) { Image(systemName: "building.columns.fill") .font(.system(size: 48)) .foregroundColor(Theme.navy) Text("Congress Tracker") .font(.nytTitle) .foregroundColor(Theme.primaryText) // Three-stripe rule HStack(spacing: 0) { Rectangle().fill(Color(hex: "B22234")).frame(height: 2) Rectangle().fill(.white).frame(height: 2) Rectangle().fill(Color(hex: "1C2D5A")).frame(height: 2) } .frame(width: 120) Text("Follow what Congress does, every day.") .font(.subheadline) .foregroundColor(Theme.secondaryText) } .padding(.top, Theme.spacing32) VStack(spacing: Theme.spacing16) { TextField("Email", text: $email) .keyboardType(.emailAddress) .textContentType(.emailAddress) .autocorrectionDisabled() .textInputAutocapitalization(.never) .focused($emailFocused) .padding() .background(RoundedRectangle(cornerRadius: Theme.cardRadius).fill(Theme.surface)) .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(emailFocused ? Theme.navy : Th eme.hairline, lineWidth: 1)) .contentShape(Rectangle()) .onTapGesture { emailFocused = true } SecureField("Password", text: $password) .textContentType(.password) .focused($passwordFocused) .padding() .background(RoundedRectangle(cornerRadius: Theme.cardRadius).fill(Theme.surface)) .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).stroke(passwordFocused ? Theme.navy :
 Theme.hairline, lineWidth: 1))

.contentShape(Rectangle())

.onTapGesture { passwordFocused = true }

HStack {

Spacer()

NavigationLink {

105 / 316

swift_space/Sources/Views/LoginView.swift

ForgotPasswordView(initialEmail: email)

} label: {

Text("Forgot password?")

.font(.subheadline)

.foregroundColor(Theme.navy)

}

}

}

if let errorMessage {

Text(errorMessage)

.font(.caption)

.foregroundColor(Theme.accentRed)

}

Button {

Task { await signIn() }

} label: {

if isLoading {

ProgressView().tint(.white)

} else {

Text("Sign In")

}

}

.buttonStyle(PrimaryButtonStyle())

.disabled(!isValid || isLoading)

.opacity(isValid ? 1 : 0.6)

NavigationLink {

SignupView()

} label: {

Text("New here? **Create an account**")

.font(.subheadline)

.foregroundColor(Theme.navy)

}

}

.padding(.horizontal, Theme.spacing24)

}

.background(Theme.background)

}

@MainActor

private func signIn() async {

isLoading = true

errorMessage = nil

defer { isLoading = false }

email = AuthInput.normalizedEmail(email)

do {

try await session.login(email: email, password: password)

} catch {

errorMessage = AuthErrorMessage.message(for: error)

}

}

}

