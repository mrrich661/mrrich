 import SwiftUI import os.log private let citizenImpactLog = Logger(subsystem: "com.michaelrichardi.followcongress", category: "citizenImpact") /// Free, always-visible plain-English paragraph on how a bill or law affects everyday /// citizens. Loads automatically and is cached on the backend after the first request.

struct CitizenImpactSectionView: View {

let billId: String

@State private var result: CitizenImpactDto?

@State private var isLoading = false

@State private var errorMessage: String?

@State private var didLoad = false

var body: some View {

VStack(alignment: .leading, spacing: Theme.spacing12) {

header

53 / 316

swift_space/Sources/Views/CitizenImpactSectionView.swift

if let result, result.available, let paragraph = result.paragraph, !paragraph.isEmpty { Text(paragraph) .font(.body) .foregroundColor(Theme.primaryText) disclaimer(result.disclaimer) } else if isLoading { loadingState } else if let errorMessage { failureState(errorMessage) } else { unavailableState } } .padding(Theme.spacing16) .cardStyle() .padding(.horizontal, Theme.spacing16) .task { if !didLoad { didLoad = true await load() } } } // MARK: - Header private var header: some View { HStack(spacing: Theme.spacing8) { Image(systemName: "person.2.fill") .foregroundColor(Theme.navy) Text("What This Means for Everyday Citizens") .font(.headline) .foregroundColor(Theme.primaryText) Spacer() Text("AI") .font(.caption2.weight(.bold)) .foregroundColor(.white) .padding(.horizontal, 6) .padding(.vertical, 2) .background(Theme.navy) .clipShape(Capsule()) } } // MARK: - States private var loadingState: some View { HStack(spacing: Theme.spacing12) { ProgressView() Text("Explaining this in plain English\u{2026}") .font(.subheadline) .foregroundColor(Theme.secondaryText) } .frame(maxWidth: .infinity, alignment: .center) .padding(.vertical, Theme.spacing16) } private var unavailableState: some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text("A plain-English explanation isn\u{2019}t available for this measure yet.") .font(.callout) .foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } } private func failureState(_ message: String) -> some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text(message) .font(.subheadline) .foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) 54 / 316 swift_space/Sources/Views/CitizenImpactSectionView.swift } } private func disclaimer(_ text: String) -> some View { Text(text) .font(.caption2) .foregroundColor(Theme.secondaryText) .padding(.top, Theme.spacing4) } // MARK: - Loading private func load() async { isLoading = true errorMessage = nil defer { isLoading = false } do { let res = try await APIClient.shared.getCitizenImpact(billId: billId) result = res if !res.available { // Leave result set; the unavailable state will show.

result = res

}

} catch {

citizenImpactLog.error("Citizen impact load failed: \(String(describing: error))") errorMessage = "Could not load this explanation. Please try again." } } } 