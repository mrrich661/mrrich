 import SwiftUI import StoreKit struct PaywallView: View { @Environment(\.dismiss) private var dismiss @Environment(AccountStore.self) private var accountStore var subtitle: String = "Unlock all features" @State private var selectedId: String = "premium.yearly" @State private var isPurchasing = false @State private var errorMessage: String?

private var items: [IAPStoreItem] {

IAPStore.shared.items

}

var body: some View {

ScrollView {

VStack(spacing: Theme.spacing24) {

// Header

VStack(spacing: Theme.spacing8) {

Image(systemName: "building.columns.fill")

.font(.system(size: 48))

.foregroundColor(Theme.navy)

Text("Congress Tracker Premium")

.font(.nytTitle2)

.foregroundColor(Theme.primaryText)

Text(subtitle)

.font(.subheadline)

.foregroundColor(Theme.secondaryText)

}

.padding(.top, Theme.spacing16)

// Benefits

VStack(alignment: .leading, spacing: Theme.spacing12) {

benefitRow(icon: "checkmark.seal.fill", text: "Full history of enacted laws (not just 120 days)") benefitRow(icon: "sparkles", text: "AI Impact Analysis \u{2014} on you & on markets") benefitRow(icon: "envelope.fill", text: "Daily email digest") benefitRow(icon: "bell.badge.fill", text: "Alerts when saved bills move") benefitRow(icon: "bookmark.fill", text: "Unlimited saved bills") } .padding(.horizontal, Theme.spacing16) if IAPStore.shared.isLoading { ProgressView() } else if IAPStore.shared.productsUnavailable { Text("Purchases are unavailable right now") .font(.subheadline) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) .padding() } else { // Plan cards VStack(spacing: Theme.spacing12) { ForEach(items, id: \.id) { item in planCard(item) } } .padding(.horizontal, Theme.spacing16) // Subscribe button Button { Task { await purchase() } } label: { 107 / 316 swift_space/Sources/Views/PaywallView.swift if isPurchasing { ProgressView().tint(.white) } else { Text(IAPStore.shared.item(selectedId).map { "Subscribe · \($0.displayPrice) / \($0.period ?
? "period")" } ?? "Subscribe")

}

}

.buttonStyle(PrimaryButtonStyle())

.disabled(isPurchasing)

.padding(.horizontal, Theme.spacing16)

// Restore

Button("Restore Purchases") {

Task {

try? await IAPStore.shared.restore()

await accountStore.load()

if accountStore.isPremium {

dismiss()

}

}

}

.font(.subheadline)

.foregroundColor(Theme.navy)

}

if let errorMessage {

Text(errorMessage)

.font(.caption)

.foregroundColor(Theme.accentRed)

}

// Legal

VStack(spacing: 4) {

Text("Subscription automatically renews unless cancelled in Settings at least 24 hours before the e nd of the current period.") HStack(spacing: 8) { Link("Terms of Use", destination: AppLinks.termsOfUse) Text("\u{00B7}") Link("Privacy Policy", destination: AppLinks.privacyPolicy) } } .font(.caption2) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) .padding(.horizontal, Theme.spacing16) } .padding(.bottom, Theme.spacing32) } .background(Theme.background) .toolbar { ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { Image(systemName: "xmark") .foregroundColor(Theme.primaryText) } } } } private func benefitRow(icon: String, text: String) -> some View { HStack(spacing: Theme.spacing12) { Image(systemName: icon) .foregroundColor(Theme.navy) .frame(width: 24) Text(text) .font(.body) .foregroundColor(Theme.primaryText) } } private func planCard(_ item: IAPStoreItem) -> some View { let isSelected = item.id == selectedId return Button { selectedId = item.id } label: { HStack { 108 / 316 swift_space/Sources/Views/PaywallView.swift VStack(alignment: .leading, spacing: 2) { HStack { Text(item.name) .font(.headline) .foregroundColor(Theme.primaryText) if item.id == "premium.yearly" { Text("Save 16%") .font(.caption2.weight(.bold)) .foregroundColor(.white) .padding(.horizontal, 6) .padding(.vertical, 2) .background(Theme.accentRed) .clipShape(Capsule()) } } Text("\(item.displayPrice) / \(item.period ?? "month")") .font(.subheadline) .foregroundColor(Theme.secondaryText) } Spacer() Image(systemName: isSelected ? "checkmark.circle.fill" : "circle") .foregroundColor(isSelected ? Theme.navy : Theme.hairline) .font(.title3) } .padding(Theme.spacing16) .background(Theme.surface) .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius)) .overlay( RoundedRectangle(cornerRadius: Theme.cardRadius) .stroke(isSelected ? Theme.navy : Theme.hairline, lineWidth: isSelected ? 2 : 1) ) } .buttonStyle(.plain) } private func purchase() async { isPurchasing = true errorMessage = nil do { let result = try await IAPStore.shared.purchase(selectedId) switch result { case .purchased:

await accountStore.load()

dismiss()

case .pending:

errorMessage = "Waiting for approval"

case .cancelled:

break

}

} catch {

errorMessage = error.localizedDescription

}

isPurchasing = false

}

}

