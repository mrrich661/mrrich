 import SwiftUI struct LawsView: View { @Environment(AccountStore.self) private var accountStore @State private var laws: [LawItemDto] = [] @State private var page = 1 @State private var totalPages = 1 @State private var isLoading = true @State private var isLoadingMore = false @State private var errorMessage: String?

@State private var limited = false

@State private var windowDays = 120

@State private var lockedCount = 0

@State private var showPaywall = false

var body: some View {

Group {

if isLoading && laws.isEmpty {

loadingPlaceholder

} else if let errorMessage, laws.isEmpty {

errorView(errorMessage)

} else if laws.isEmpty {

emptyView

} else {

lawsList

}

}

.navigationTitle("Laws")

.onDisappear { SpeechReader.shared.stop() }

.task {

await loadLaws(reset: true)

}

.refreshable {

await loadLaws(reset: true)

}

.sheet(isPresented: $showPaywall, onDismiss: {

Task {

101 / 316

swift_space/Sources/Views/LawsView.swift

await accountStore.load()

await loadLaws(reset: true)

}

}) {

NavigationStack {

PaywallView(subtitle: "Unlock the full history of enacted laws") } } } private var lawsList: some View { VStack(spacing: 0) { if limited { freeLimitBanner } List { ForEach(laws, id: \.billId) { law in NavigationLink(value: law.billId) { LawRow(law: law) } .listRowBackground(Theme.surface) .onAppear { if law.billId == laws.last?.billId && page < totalPages { Task { await loadLaws(reset: false) } } } } if isLoadingMore { HStack { Spacer() ProgressView() Spacer() } .listRowBackground(Theme.background) } if limited && lockedCount > 0 && page >= totalPages && !isLoadingMore { lockedFooter .listRowBackground(Theme.background) .listRowSeparator(.hidden) } } .listStyle(.plain) .navigationDestination(for: String.self) { billId in BillDetailView(billId: billId) } } } private var freeLimitBanner: some View { VStack(alignment: .leading, spacing: Theme.spacing4) { HStack(spacing: Theme.spacing8) { Image(systemName: "lock.fill") .font(.caption) .foregroundColor(Theme.navy) Text("Free plan \u{2014} last \(windowDays) days only") .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.primaryText) Spacer() Button("Unlock All") { showPaywall = true } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } Text("You\u{2019}re seeing only laws signed in the last \(windowDays) days. Upgrade to Premium to browse ev ery enacted law.") .font(.caption) .foregroundColor(Theme.secondaryText) } .padding(Theme.spacing16) .background(Theme.surface) .overlay( Rectangle().fill(Theme.hairline).frame(height: 1), alignment: .bottom ) } 102 / 316 swift_space/Sources/Views/LawsView.swift private var lockedFooter: some View { VStack(spacing: Theme.spacing12) { Image(systemName: "lock.circle.fill") .font(.system(size: 40)) .foregroundColor(Theme.navy) Text("\(lockedCount)+ more laws locked") .font(.nytHeadline) .foregroundColor(Theme.primaryText) Text("Full access to every enacted law \u{2014} not just the last \(windowDays) days \u{2014} is included w ith Premium.") .font(.subheadline) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) Button("Upgrade to Premium") { showPaywall = true } .buttonStyle(PrimaryButtonStyle()) .padding(.horizontal, Theme.spacing24) } .frame(maxWidth: .infinity) .padding(.vertical, Theme.spacing24) .padding(.horizontal, Theme.spacing16) } private var loadingPlaceholder: some View { List { ForEach(0..<8, id: \.self) { _ in RoundedRectangle(cornerRadius: 8) .fill(Theme.surface) .frame(height: 80) } } .listStyle(.plain) .redacted(reason: .placeholder) } private func errorView(_ message: String) -> some View { VStack(spacing: Theme.spacing16) { Image(systemName: "exclamationmark.triangle") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text(message).font(.subheadline).foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await loadLaws(reset: true) } } .buttonStyle(SecondaryButtonStyle()) .frame(width: 160) } } private var emptyView: some View { VStack(spacing: Theme.spacing16) { Image(systemName: "checkmark.seal") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text("No laws found") .font(.nytHeadline) .foregroundColor(Theme.primaryText) } } private func loadLaws(reset: Bool) async { if reset { page = 1 isLoading = true } else { page += 1 isLoadingMore = true } errorMessage = nil do { let response = try await APIClient.shared.getLaws(page: String(page)) if reset { laws = response.items } else { laws.append(contentsOf: response.items) } 103 / 316 swift_space/Sources/Views/LawsView.swift totalPages = Int(response.totalPages) limited = response.limited windowDays = Int(response.windowDays) lockedCount = Int(response.lockedCount) } catch { if laws.isEmpty { errorMessage = "Failed to load laws" } } isLoading = false isLoadingMore = false } } struct LawRow: View { let law: LawItemDto private var reader: SpeechReader { SpeechReader.shared } private var isReading: Bool { reader.isSpeaking(law.billId) } private var spokenText: String { "\(law.lawNumber). \(law.title)" } var body: some View { VStack(alignment: .leading, spacing: Theme.spacing4) { HStack(alignment: .center) { Text(law.lawNumber) .font(.caption.weight(.semibold)) .foregroundColor(.white) .padding(.horizontal, 8) .padding(.vertical, 3) .background(Theme.navy) .clipShape(RoundedRectangle(cornerRadius: Theme.chipRadius)) Spacer() Button { reader.toggle(id: law.billId, text: spokenText) } label: { Image(systemName: isReading ? "stop.circle.fill" : "play.circle.fill") .font(.title2) .foregroundColor(Theme.navy) .symbolEffect(.pulse, isActive: isReading) } .buttonStyle(.borderless) .accessibilityLabel(isReading ? "Stop reading this law" : "Listen to this law") } Text(law.title) .font(.nytBody) .foregroundColor(Theme.primaryText) .lineLimit(3) HStack { Text("Signed \(formatDate(law.signedDate))") .font(.caption) .foregroundColor(Theme.secondaryText) Spacer() Text(law.displayNumber) .font(.monoCaption) .foregroundColor(Theme.navy) } if let sponsor = parseSponsor(from: law.sponsor) { Text(sponsor.formatted) .font(.caption) .foregroundColor(Theme.secondaryText) } } .padding(.vertical, Theme.spacing4) } private func formatDate(_ dateStr: String) -> String { let f = DateFormatter() 104 / 316 swift_space/Sources/Views/LawsView.swift f.dateFormat = "yyyy-MM-dd" guard let d = f.date(from: dateStr) else { return dateStr } let out = DateFormatter() out.dateStyle = .medium return out.string(from: d) } } 