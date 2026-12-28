 import SwiftUI struct SavedView: View { @Environment(AccountStore.self) private var accountStore @Environment(AppRouter.self) private var router @State private var saved: SavedListResponseDto?

@State private var isLoading = true

@State private var errorMessage: String?

@State private var showPaywall = false

var body: some View {

Group {

if isLoading && saved == nil {

ProgressView()

.frame(maxWidth: .infinity, maxHeight: .infinity)

} else if let errorMessage, saved == nil {

errorView(errorMessage)

} else if let saved {

if saved.items.isEmpty {

emptyView

} else {

savedList(saved)

}

}

}

.navigationTitle("Saved")

.task {

await loadSaved()

}

.refreshable {

await loadSaved()

}

.sheet(isPresented: $showPaywall) {

NavigationStack {

PaywallView(subtitle: "You've saved 5 bills")

}

}

}

private func savedList(_ saved: SavedListResponseDto) -> some View { VStack(spacing: 0) { if !accountStore.isPremium { saveLimitBanner(saved) } else if accountStore.account?.pushAlertsEnabled == true { Text("You'll get alerts when these bills move.") .font(.caption) .foregroundColor(Theme.secondaryText) .padding(.horizontal, Theme.spacing16) .padding(.vertical, Theme.spacing8) } 113 / 316 swift_space/Sources/Views/SavedView.swift List { ForEach(saved.items, id: \.billId) { bill in NavigationLink(value: bill.billId) { SavedBillRow(bill: bill) } .listRowBackground(Theme.surface) } .onDelete(perform: deleteBill) } .listStyle(.plain) .navigationDestination(for: String.self) { billId in BillDetailView(billId: billId) } } } private func saveLimitBanner(_ saved: SavedListResponseDto) -> some View { HStack { Text("\(Int(saved.savedCount)) of 5 saved") .font(.subheadline) .foregroundColor(Theme.primaryText) Spacer() Button("Go Unlimited") { showPaywall = true } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } .padding(Theme.spacing16) .background(Theme.surface) .overlay( Rectangle().fill(Theme.hairline).frame(height: 1), alignment: .bottom ) } private var emptyView: some View { VStack(spacing: Theme.spacing16) { Image(systemName: "bookmark") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text("No saved bills yet") .font(.nytHeadline) .foregroundColor(Theme.primaryText) Text("Tap the bookmark on any bill to follow it.") .font(.caption) .foregroundColor(Theme.secondaryText) Button("Browse Today's Feed") { router.selectedTab = .feed } .buttonStyle(PrimaryButtonStyle()) .padding(.horizontal, Theme.spacing32) } } private func errorView(_ message: String) -> some View { VStack(spacing: Theme.spacing16) { Image(systemName: "exclamationmark.triangle") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text(message).font(.subheadline).foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await loadSaved() } } .buttonStyle(SecondaryButtonStyle()) .frame(width: 160) } } private func loadSaved() async { isLoading = true errorMessage = nil do { saved = try await APIClient.shared.getSaved() } catch { if saved == nil { errorMessage = "Failed to load saved bills" 114 / 316 swift_space/Sources/Views/SavedView.swift } } isLoading = false } private func deleteBill(at offsets: IndexSet) { guard var items = saved?.items else { return } for index in offsets { let bill = items[index] Task { do { _ = try await APIClient.shared.unsaveBill(billId: bill.billId) await loadSaved() await accountStore.load() } catch {} } } } } struct SavedBillRow: View { let bill: SavedBillDto var body: some View { VStack(alignment: .leading, spacing: Theme.spacing4) { Text(bill.displayNumber) .font(.monoCaption) .foregroundColor(Theme.navy) Text(bill.title) .font(.nytBody) .foregroundColor(Theme.primaryText) .lineLimit(3) if let sponsor = parseSponsor(from: bill.sponsor) { Text(sponsor.formatted) .font(.caption) .foregroundColor(Theme.secondaryText) } if let date = bill.latestActionDate { Text(bill.latestActionText ?? date) .font(.caption) .foregroundColor(Theme.secondaryText) .lineLimit(2) } } .padding(.vertical, Theme.spacing4) } } 