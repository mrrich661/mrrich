 import SwiftUI struct FeedView: View { @State private var feed: FeedResponseDto?

@State private var isLoading = true

@State private var errorMessage: String?

@State private var currentDate: String?

@State private var chamber: String = "both"

@State private var showDatePicker = false

@State private var pickerDate = Date()

var body: some View {

Group {

if isLoading && feed == nil {

loadingView

} else if let errorMessage {

errorView(errorMessage)

} else if let feed {

feedContent(feed)

}

}

.navigationTitle("Daily Feed")

.toolbar {

89 / 316

swift_space/Sources/Views/FeedView.swift

ToolbarItem(placement: .topBarTrailing) {

Button {

showDatePicker = true

} label: {

Image(systemName: "calendar")

}

}

}

.sheet(isPresented: $showDatePicker) {

datePickerSheet

}

.task {

await loadFeed()

}

.refreshable {

await loadFeed()

}

}

private func feedContent(_ feed: FeedResponseDto) -> some View { ScrollView { VStack(spacing: 0) { // Session activity ticker SessionTickerCard() // Date navigation dateNavigation(feed) // Summary pills summaryPills(feed.items) // Chamber filter chamberPicker if feed.items.isEmpty { emptyState(feed) } else { feedList(feed.items) } } } .background(Theme.background) } private func dateNavigation(_ feed: FeedResponseDto) -> some View { HStack { Button { if let prev = feed.previousDateWithActivity { currentDate = prev Task { await loadFeed() } } } label: { Image(systemName: "chevron.left") .foregroundColor(feed.previousDateWithActivity != nil ? Theme.navy : Theme.hairline) } .disabled(feed.previousDateWithActivity == nil) Spacer() Text(formatDateHeader(feed.date)) .font(.nytHeadline) .foregroundColor(Theme.primaryText) Spacer() Button { if let next = feed.nextDateWithActivity { currentDate = next Task { await loadFeed() } } } label: { Image(systemName: "chevron.right") .foregroundColor(feed.nextDateWithActivity != nil ? Theme.navy : Theme.hairline) } .disabled(feed.nextDateWithActivity == nil) } .padding(.horizontal, Theme.spacing16) .padding(.vertical, Theme.spacing12) 90 / 316 swift_space/Sources/Views/FeedView.swift } private func summaryPills(_ items: [FeedItemDto]) -> some View { let passedHouse = items.filter { $0.eventType == "passed_house" }.count let passedSenate = items.filter { $0.eventType == "passed_senate" }.count let becameLaw = items.filter { $0.eventType == "became_law" }.count return HStack(spacing: Theme.spacing8) { if passedHouse > 0 { pillBadge("Passed House \(passedHouse)", color: Theme.navy) } if passedSenate > 0 { pillBadge("Passed Senate \(passedSenate)", color: Theme.navy) } if becameLaw > 0 { pillBadge("Became Law \(becameLaw)", color: Theme.accentRed) } Spacer() } .padding(.horizontal, Theme.spacing16) .padding(.bottom, Theme.spacing8) } private func pillBadge(_ text: String, color: Color) -> some View { Text(text) .font(.caption2.weight(.semibold)) .foregroundColor(.white) .padding(.horizontal, 8) .padding(.vertical, 4) .background(color) .clipShape(Capsule()) } private var chamberPicker: some View { Picker("Chamber", selection: $chamber) { Text("Both").tag("both") Text("House").tag("house") Text("Senate").tag("senate") } .pickerStyle(.segmented) .padding(.horizontal, Theme.spacing16) .padding(.bottom, Theme.spacing8) .onChange(of: chamber) { _, _ in Task { await loadFeed() } } } private func feedList(_ items: [FeedItemDto]) -> some View { let grouped = groupByEventType(items) return LazyVStack(alignment: .leading, spacing: 0) { ForEach(grouped, id: \.0) { section in sectionHeader(section.0) ForEach(section.1, id: \.billId) { item in NavigationLink(value: item.billId) { FeedItemRow(item: item) } .buttonStyle(.plain) Divider().padding(.leading, Theme.spacing16) } } } .navigationDestination(for: String.self) { billId in BillDetailView(billId: billId) } } private func sectionHeader(_ type: String) -> some View { let titles: [String: String] = [ "became_law": "Signed into Law", "to_president": "Sent to the President", "passed_senate": "Passed the Senate", "passed_house": "Passed the House", ] return Text(titles[type] ?? type) .font(.headline) .foregroundColor(Theme.primaryText) 91 / 316 swift_space/Sources/Views/FeedView.swift .padding(.horizontal, Theme.spacing16) .padding(.top, Theme.spacing16) .padding(.bottom, Theme.spacing8) } private func groupByEventType(_ items: [FeedItemDto]) -> [(String, [FeedItemDto])] { let order = ["became_law", "to_president", "passed_senate", "passed_house"] var result: [(String, [FeedItemDto])] = [] for type in order { let matching = items.filter { $0.eventType == type } if !matching.isEmpty { result.append((type, matching)) } } return result } private func emptyState(_ feed: FeedResponseDto) -> some View { VStack(spacing: Theme.spacing16) { Image(systemName: "calendar.badge.exclamationmark") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text("No floor actions on this day") .font(.nytHeadline) .foregroundColor(Theme.primaryText) Text("Congress may not have been in session.") .font(.caption) .foregroundColor(Theme.secondaryText) if let prev = feed.previousDateWithActivity { Button("Go to \(formatDateShort(prev))") { currentDate = prev Task { await loadFeed() } } .buttonStyle(PrimaryButtonStyle()) .padding(.horizontal, Theme.spacing32) } } .padding(.top, 60) } private var loadingView: some View { VStack(spacing: Theme.spacing8) { ForEach(0..<5, id: \.self) { _ in RoundedRectangle(cornerRadius: 8) .fill(Theme.surface) .frame(height: 80) .padding(.horizontal, Theme.spacing16) } } .redacted(reason: .placeholder) .padding(.top, Theme.spacing16) } private func errorView(_ message: String) -> some View { VStack(spacing: Theme.spacing16) { Image(systemName: "exclamationmark.triangle") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text(message) .font(.subheadline) .foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await loadFeed() } } .buttonStyle(SecondaryButtonStyle()) .frame(width: 160) } .padding(.top, 60) } private var datePickerSheet: some View { NavigationStack { DatePicker("Select Date", selection: $pickerDate, in: ...Date(), displayedComponents: .date) .datePickerStyle(.graphical) .padding() .navigationTitle("Select Date") 92 / 316 swift_space/Sources/Views/FeedView.swift .navigationBarTitleDisplayMode(.inline) .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { let formatter = DateFormatter() formatter.dateFormat = "yyyy-MM-dd" currentDate = formatter.string(from: pickerDate) showDatePicker = false Task { await loadFeed() } } } ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showDatePicker = false } } } } .presentationDetents([.medium]) } private func loadFeed() async { isLoading = true errorMessage = nil do { feed = try await APIClient.shared.getFeed( date: currentDate, chamber: chamber == "both" ? nil : chamber ) } catch { if feed == nil { errorMessage = "Failed to load feed" } } isLoading = false } private func formatDateHeader(_ dateStr: String) -> String { let formatter = DateFormatter() formatter.dateFormat = "yyyy-MM-dd" guard let date = formatter.date(from: dateStr) else { return dateStr } let display = DateFormatter() display.dateFormat = "EEEE, MMMM d, yyyy" return display.string(from: date) } private func formatDateShort(_ dateStr: String) -> String { let formatter = DateFormatter() formatter.dateFormat = "yyyy-MM-dd" guard let date = formatter.date(from: dateStr) else { return dateStr } let display = DateFormatter() display.dateStyle = .medium return display.string(from: date) } } struct FeedItemRow: View { let item: FeedItemDto var body: some View { HStack(alignment: .top, spacing: Theme.spacing12) { eventBadge VStack(alignment: .leading, spacing: Theme.spacing4) { Text(item.displayNumber) .font(.monoCaption) .foregroundColor(Theme.navy) Text(item.title) .font(.nytBody) .foregroundColor(Theme.primaryText) .lineLimit(3) Text(item.actionText) .font(.caption) .foregroundColor(Theme.secondaryText) .lineLimit(2) if let sponsor = parseSponsor(from: item.sponsor) { Text(sponsor.formatted) .font(.caption) .foregroundColor(Theme.secondaryText) 93 / 316 swift_space/Sources/Views/FeedView.swift } } Spacer(minLength: 0) Image(systemName: "chevron.right") .font(.caption) .foregroundColor(Theme.hairline) } .padding(Theme.spacing16) } private var eventBadge: some View { let (icon, label, color) = eventInfo(item.eventType) return VStack(spacing: 2) { Image(systemName: icon) .font(.system(size: 20)) .foregroundColor(color) Text(label) .font(.system(size: 9, weight: .semibold)) .foregroundColor(color) } .frame(width: 44) } private func eventInfo(_ type: String) -> (String, String, Color) { switch type { case "became_law": return ("checkmark.seal.fill", "Law", Theme.accentRed) case "to_president": return ("paperplane.fill", "President", Theme.navy) case "passed_senate": return ("building.columns", "Senate", Theme.navy) case "passed_house": return ("building.columns", "House", Theme.navy) default: return ("doc", type, Theme.secondaryText) } } } /// Compact "ticker" shown at the top of the Daily Feed: how many days each /// chamber has been in session and how many recorded votes it has held, with a /// tap-through to the full Congress-at-a-Glance screen and attendance scoreboard.

struct SessionTickerCard: View {

@State private var activity: SessionActivityDto?

@State private var isLoading = true

var body: some View {

NavigationLink {

SessionActivityView()

} label: {

VStack(alignment: .leading, spacing: Theme.spacing8) {

HStack {

Image(systemName: "chart.bar.fill")

.font(.caption)

.foregroundColor(Theme.navy)

Text("Congress at a Glance")

.font(.caption.weight(.bold))

.foregroundColor(Theme.primaryText)

Spacer()

Image(systemName: "chevron.right")

.font(.caption2)

.foregroundColor(Theme.hairline)

}

if let activity {

HStack(spacing: Theme.spacing8) {

ForEach(orderedChambers(activity.chambers), id: \.chamber) { c in tickerChip(c) } } } else if isLoading { Text("Loading session activity\u{2026}") .font(.caption2) .foregroundColor(Theme.secondaryText) } else { Text("Days in session \u{00B7} recorded votes \u{00B7} who voted") .font(.caption2) .foregroundColor(Theme.secondaryText) } } .padding(Theme.spacing12) 94 / 316 swift_space/Sources/Views/FeedView.swift .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.surface) .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius)) .overlay( RoundedRectangle(cornerRadius: Theme.cardRadius) .stroke(Theme.hairline, lineWidth: 0.5) ) } .buttonStyle(.plain) .padding(.horizontal, Theme.spacing16) .padding(.top, Theme.spacing12) .task { if activity == nil { await load() } } } private func tickerChip(_ c: ChamberActivityDto) -> some View { VStack(alignment: .leading, spacing: 2) { Text(shortChamber(c.chamber)) .font(.caption2.weight(.bold)) .foregroundColor(Theme.navy) Text("\(Int(c.sessionDays)) days") .font(.caption.weight(.semibold)) .foregroundColor(Theme.primaryText) Text("\(Int(c.totalVotes)) votes") .font(.caption2) .foregroundColor(Theme.secondaryText) } .frame(maxWidth: .infinity, alignment: .leading) .padding(.horizontal, Theme.spacing8) .padding(.vertical, 6) .background(Theme.background) .clipShape(RoundedRectangle(cornerRadius: Theme.chipRadius)) } private func shortChamber(_ chamber: String) -> String { switch chamber.lowercased() { case "house": return "HOUSE" case "senate": return "SENATE" default: return chamber.uppercased() } } private func orderedChambers(_ chambers: [ChamberActivityDto]) -> [ChamberActivityDto] { let order = ["house", "senate"] return chambers.sorted { a, b in (order.firstIndex(of: a.chamber.lowercased()) ?? 9) < (order.firstIndex(of: b.chamber.lowercased()) ?? 9) } } private func load() async { isLoading = true defer { isLoading = false } activity = try? await APIClient.shared.getActivity() } } 