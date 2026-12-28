 import SwiftUI import StoreKit import UserNotifications struct SettingsView: View { @Environment(Session.self) private var session @Environment(AccountStore.self) private var accountStore @AppStorage("appearance") private var appearance: String = "system" @State private var showPaywall = false @State private var showManageSubs = false @State private var showDeleteAlert = false @State private var digestEmail = "" @State private var digestEnabled = false @State private var pushEnabled = false @State private var isSaving = false @State private var prefMessage: String?

var body: some View {

Form {

accountSection

premiumSection

digestSection

notificationsSection

appearanceSection

aboutSection

accountActionsSection

}

.navigationTitle("Settings")

.sheet(isPresented: $showPaywall) {

NavigationStack {

PaywallView(subtitle: "Unlock all features")

}

}

.manageSubscriptionsSheet(isPresented: $showManageSubs)

.alert("Delete Account", isPresented: $showDeleteAlert) {

Button("Delete", role: .destructive) {

Task {

try? await session.deleteAccount()

}

}

Button("Cancel", role: .cancel) {}

} message: {

Text("This will permanently delete your account and all data. This cannot be undone.") } .task { await accountStore.load() digestEmail = accountStore.account?.digestEmail ?? session.user?.email ?? "" digestEnabled = accountStore.account?.digestEnabled ?? false pushEnabled = accountStore.account?.pushAlertsEnabled ?? false } } 124 / 316 swift_space/Sources/Views/SettingsView.swift // MARK: - Sections private var accountSection: some View { Section("Account") { if let user = session.user { LabeledContent("Name", value: user.name) LabeledContent("Email", value: user.email) } HStack { if accountStore.isPremium { Image(systemName: "star.fill") .foregroundColor(.yellow) Text("Premium") .foregroundColor(Theme.primaryText) } else { Text("Free plan") .foregroundColor(Theme.secondaryText) } } } } private var premiumSection: some View { Section("Premium") { if accountStore.isPremium { Button("Manage Subscription") { showManageSubs = true } } else { VStack(alignment: .leading, spacing: Theme.spacing8) { Text("Upgrade to Premium") .font(.headline) VStack(alignment: .leading, spacing: 4) { Label("Daily email digest", systemImage: "envelope.fill") Label("Alerts for saved bills", systemImage: "bell.badge.fill") Label("Unlimited saved bills", systemImage: "bookmark.fill") } .font(.subheadline) .foregroundColor(Theme.secondaryText) } Button("View Plans") { showPaywall = true } .buttonStyle(PrimaryButtonStyle()) } } } private var digestSection: some View { Section { if accountStore.isPremium { TextField("Email for digest", text: $digestEmail) .keyboardType(.emailAddress) .textContentType(.emailAddress) .autocorrectionDisabled() .textInputAutocapitalization(.never) Toggle("Send me the daily digest", isOn: $digestEnabled) if let prefMessage { Text(prefMessage) .font(.caption) .foregroundColor(Theme.accentRed) } Button(isSaving ? "Saving..." : "Save Digest Settings") { Task { await saveDigest() } } .disabled(isSaving) } else { Button { showPaywall = true } label: { HStack { Image(systemName: "lock.fill") Text("Daily Email Digest") 125 / 316 swift_space/Sources/Views/SettingsView.swift Spacer() Text("Premium") .font(.caption) .foregroundColor(Theme.secondaryText) } } } } header: { Text("Daily Email Digest") } footer: { Text("Every morning: bills passed by the House and Senate and new laws from the previous day.") } } private var notificationsSection: some View { Section("Notifications") { if accountStore.isPremium { Toggle("Alerts for saved bills", isOn: $pushEnabled) .onChange(of: pushEnabled) { _, newValue in Task { await togglePush(newValue) } } } else { Button { showPaywall = true } label: { HStack { Image(systemName: "lock.fill") Text("Alerts for saved bills") Spacer() Text("Premium") .font(.caption) .foregroundColor(Theme.secondaryText) } } } } } private var appearanceSection: some View { Section("Appearance") { Picker("Theme", selection: $appearance) { Text("System").tag("system") Text("Light").tag("light") Text("Dark").tag("dark") } .pickerStyle(.segmented) } } private var aboutSection: some View { Section("About") { NavigationLink("About Congress Tracker") { AboutView() } Link("Privacy Policy", destination: AppLinks.privacyPolicy) Link("Terms of Use", destination: AppLinks.termsOfUse) Button("Restore Purchases") { Task { try? await IAPStore.shared.restore() await accountStore.load() } } } } private var accountActionsSection: some View { Section { NavigationLink("Change Password") { ChangePasswordView() } Button("Log Out") { session.logout() } Button("Delete Account", role: .destructive) { showDeleteAlert = true } 126 / 316 swift_space/Sources/Views/SettingsView.swift } } // MARK: - Actions private func saveDigest() async { isSaving = true prefMessage = nil do { try await accountStore.updatePreferences( digestEmail: digestEmail.isEmpty ? nil : digestEmail, digestEnabled: digestEnabled ) } catch { prefMessage = "Failed to save settings" } isSaving = false } @MainActor private func togglePush(_ enabled: Bool) async { if enabled { let center = UNUserNotificationCenter.current() let settings = await center.notificationSettings() if settings.authorizationStatus == .notDetermined { let granted = (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false if !granted { pushEnabled = false return } UIApplication.shared.registerForRemoteNotifications() } else if settings.authorizationStatus == .denied { pushEnabled = false return } } do { try await accountStore.updatePreferences(pushAlertsEnabled: enabled) } catch { pushEnabled = !enabled } } } 