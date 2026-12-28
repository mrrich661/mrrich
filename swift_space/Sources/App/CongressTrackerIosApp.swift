 import SwiftUI import StoreKit import UserNotifications import os.log @main struct CongressTrackerIosApp: App { @State private var session = Session() @State private var accountStore = AccountStore() @State private var router = AppRouter() @AppStorage("appearance") private var appearance: String = "system" @State private var hasSeenMission = false @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate var body: some Scene { WindowGroup { Group { if ProcessInfo.processInfo.arguments.contains("-reviewPaywall") { NavigationStack { PaywallView(subtitle: "Unlock all features") } } else if !hasSeenMission { WelcomeMissionView { hasSeenMission = true } } else if session.isLoading { SplashView() 27 / 316 swift_space/Sources/App/CongressTrackerIosApp.swift } else if session.isAuthenticated { MainTabView() } else { NavigationStack { LoginView() } } } .environment(session) .environment(accountStore) .environment(router) .preferredColorScheme(colorScheme) .task { // Deliver every verified purchase to the backend for real App Store receipt // verification, then refresh the account so premium unlocks immediately.

IAPStore.shared.deliver = { delivery in

if delivery.isSimulated {

// In-editor preview: no real purchase happened, nothing to verify.

return true

}

do {

_ = try await APIClient.shared.verify(

body: VerifyTransactionDto(signedTransaction: delivery.signedTransaction)) await accountStore.load() return true } catch APIError.http(let status, _) where (400...499).contains(status) { // The server permanently rejected this transaction (e.g. wrong app):

// finish it so the App Store does not hand it back forever.

return true

} catch {

// Transient (network / 5xx): keep the purchase unfinished so it retries.

return false

}

}

await IAPStore.shared.start()

}

.iapPreviewNotice()

.task {

let configurationLog = Logger(subsystem: "com.michaelrichardi.followcongress", category: "configuration ") #if DEBUG configurationLog.notice("API configuration=Debug host=\(AppConfig.apiBaseURL?.host ?? "unset", privacy:
 .public)")

#else

configurationLog.notice("API configuration=Release host=\(AppConfig.apiBaseURL?.host ?? "unset", privac y: .public)") #endif #if targetEnvironment(simulator) if ProcessInfo.processInfo.arguments.contains("-authRegression") { await AuthRegressionChecks.run() } #endif // Preview-only: create a throwaway demo account so screens can be checked // without typing. Only triggered by a launch argument, which App Store // users cannot pass.

if ProcessInfo.processInfo.arguments.contains("-previewDemo") { let suffix = UUID().uuidString.prefix(8).lowercased() let pw = "Pv" + UUID().uuidString + "#9" let log = Logger(subsystem: "com.michaelrichardi.followcongress", category: "preview") log.notice("previewDemo: signing up demo account") do { let resp = try await APIClient.shared.signup( body: SignupDto(email: "preview-\(suffix)@followcongress.app", password: pw, name: "Preview ")) APIClient.shared.authToken = resp.token log.notice("previewDemo: signed in") } catch { log.error("previewDemo failed: \(String(describing: error), privacy: .public)") } } await session.checkAuth() if session.isAuthenticated { await accountStore.load() } } } 28 / 316 swift_space/Sources/App/CongressTrackerIosApp.swift } private var colorScheme: ColorScheme? { switch appearance { case "light": return .light case "dark": return .dark default: return nil } } } class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate { func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOp tionsKey: Any]?) -> Bool { UNUserNotificationCenter.current().delegate = self URLCache.shared = URLCache(memoryCapacity: 50_000_000, diskCapacity: 200_000_000) return true } func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .list, .sound, .badge] } func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) { let token = deviceToken.map { String(format: "%02x", $0) }.joined() Task { do { _ = try await APIClient.shared.upsertToken(body: PushTokenDto(token: token)) } catch { // Push token registration failed silently } } } } 