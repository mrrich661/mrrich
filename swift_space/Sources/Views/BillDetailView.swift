 import SwiftUI struct BillDetailView: View { let billId: String @Environment(AccountStore.self) private var accountStore @State private var detail: BillDetailDto?

@State private var isLoading = true

@State private var errorMessage: String?

@State private var showPaywall = false

@State private var showAllActions = false

var body: some View {

Group {

if isLoading && detail == nil {

ProgressView()

.frame(maxWidth: .infinity, maxHeight: .infinity)

} else if let errorMessage, detail == nil {

errorView(errorMessage)

} else if let detail {

detailContent(detail)

}

}

.navigationTitle(detail?.displayNumber ?? "Bill")

.navigationBarTitleDisplayMode(.inline)

.toolbar {

if let detail {

ToolbarItem(placement: .topBarTrailing) {

HStack(spacing: 16) {

Button {

Task { await toggleSave() }

} label: {

Image(systemName: detail.isSaved ? "bookmark.fill" : "bookmark") .foregroundColor(Theme.navy) } .symbolEffect(.bounce, value: detail.isSaved) if let url = URL(string: detail.congressGovUrl) { ShareLink(item: url) { Image(systemName: "square.and.arrow.up") .foregroundColor(Theme.navy) } } } } } } .task { await loadDetail() } .onDisappear { SpeechReader.shared.stop() } .sheet(isPresented: $showPaywall) { NavigationStack { PaywallView(subtitle: "Unlock AI Impact Analysis & more") } } } private func detailContent(_ d: BillDetailDto) -> some View { ScrollView { VStack(alignment: .leading, spacing: Theme.spacing16) { // Header headerSection(d) // Plain-English effect appears before the full official summary.

if let summary = d.citizenSummary, !summary.isEmpty {

VStack(alignment: .leading, spacing: 10) {

Text("WHAT THIS MEANS FOR EVERYDAY CITIZENS").font(.caption.bold()).foregroundStyle(Theme.liber tyRed) Text(summary).font(.body) Button { SpeechReader.shared.toggle(id: billId, text: summary) } label: { Label(SpeechReader.shared.isSpeaking(billId) ? "Stop" : "Listen", systemImage: Speec hReader.shared.isSpeaking(billId) ? "stop.circle.fill" : "play.circle.fill") } }.cardStyle().padding(.horizontal, Theme.spacing16) } else { CitizenImpactSectionView(billId: billId) } 46 / 316 swift_space/Sources/Views/BillDetailView.swift summarySection(d) // AI Impact Analysis ImpactSectionView(billId: billId) { showPaywall = true } // Sponsor sponsorSection(d) // Latest Action if let actionText = d.latestActionText { latestActionCard(d.latestActionDate, actionText) } // Votes if !d.votes.isEmpty { votesSection(d.votes) } // Timeline if !d.actions.isEmpty { timelineSection(d.actions) } // Full text button if let url = URL(string: d.textUrl) { Link(destination: url) { HStack { Image(systemName: "doc.text") Text("Read Full Text on Congress.gov") } } .buttonStyle(PrimaryButtonStyle()) .padding(.horizontal, Theme.spacing16) } } .padding(.bottom, Theme.spacing32) } .background(Theme.background) } // MARK: - Sections private func headerSection(_ d: BillDetailDto) -> some View { VStack(alignment: .leading, spacing: Theme.spacing8) { HStack { Text(d.displayNumber) .font(.caption.weight(.semibold)) .foregroundColor(.white) .padding(.horizontal, 8) .padding(.vertical, 4) .background(Theme.navy) .clipShape(RoundedRectangle(cornerRadius: Theme.chipRadius)) Text("\(ordinal(Int(d.congress))) Congress") .font(.caption) .foregroundColor(Theme.secondaryText) } Text(d.title) .font(.nytTitle2) .foregroundColor(Theme.primaryText) if let lawNumber = d.lawNumber { HStack(spacing: 4) { Image(systemName: "checkmark.seal.fill") .foregroundColor(Theme.accentRed) Text(lawNumber) .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.accentRed) } } } .padding(.horizontal, Theme.spacing16) .padding(.top, Theme.spacing8) } 47 / 316 swift_space/Sources/Views/BillDetailView.swift private func summarySection(_ d: BillDetailDto) -> some View { VStack(alignment: .leading, spacing: Theme.spacing8) { HStack { Text("Summary") .font(.headline) .foregroundColor(Theme.primaryText) Spacer() let spoken = "\(d.title). \(d.summary ?? "A summary has not been published yet.")" let reading = SpeechReader.shared.isSpeaking(d.billId) Button { SpeechReader.shared.toggle(id: d.billId, text: spoken) } label: { HStack(spacing: 6) { Image(systemName: reading ? "stop.circle.fill" : "play.circle.fill") .symbolEffect(.pulse, isActive: reading) Text(reading ? "Stop" : "Listen") .font(.subheadline.weight(.semibold)) } .foregroundColor(Theme.navy) } .buttonStyle(.borderless) .accessibilityLabel(reading ? "Stop reading the summary" : "Listen to the summary") } if let summary = d.summary { Text(summary) .font(.body) .foregroundColor(Theme.primaryText) .fixedSize(horizontal: false, vertical: true) if let summaryDate = d.summaryDate { Text("Summary as of \(summaryDate)") .font(.caption) .foregroundColor(Theme.secondaryText) } } else { Text("A summary has not been published yet.") .font(.body) .foregroundColor(Theme.secondaryText) .italic() } } .padding(.horizontal, Theme.spacing16) .padding(Theme.spacing16) .cardStyle() .padding(.horizontal, Theme.spacing16) } private func sponsorSection(_ d: BillDetailDto) -> some View { Group { if let sponsor = parseSponsor(from: d.sponsor) { VStack(alignment: .leading, spacing: Theme.spacing4) { Text("Sponsor") .font(.headline) .foregroundColor(Theme.primaryText) Text(sponsor.formatted) .font(.body) .foregroundColor(Theme.primaryText) HStack(spacing: Theme.spacing16) { if let date = d.introducedDate { Text("Introduced \(date)") .font(.caption) .foregroundColor(Theme.secondaryText) } Text("\(Int(d.cosponsorCount)) cosponsors") .font(.caption) .foregroundColor(Theme.secondaryText) } } .padding(Theme.spacing16) .cardStyle() .padding(.horizontal, Theme.spacing16) } } } 48 / 316 swift_space/Sources/Views/BillDetailView.swift private func latestActionCard(_ date: String?, _ text: String) -> some View { VStack(alignment: .leading, spacing: Theme.spacing4) { Text("Latest Action") .font(.headline) .foregroundColor(Theme.primaryText) if let date { Text(date) .font(.caption) .foregroundColor(Theme.secondaryText) } Text(text) .font(.body) .foregroundColor(Theme.primaryText) } .padding(Theme.spacing16) .cardStyle() .padding(.horizontal, Theme.spacing16) } /// The same roll call can appear on several actions; show each recorded vote once.

private func uniqueVotes(_ votes: [VoteDto]) -> [VoteDto] {

var seen = Set<String>()

return votes.filter { v in

guard let roll = v.rollNumber else { return true }

let key = "\(v.chamber ?? "")-\(v.congress.map { Int($0) } ?? 0)-\(v.session.map { Int($0) } ?? 0)-\(Int(ro ll))" return seen.insert(key).inserted } } private func votesSection(_ votes: [VoteDto]) -> some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text("Votes") .font(.headline) .foregroundColor(Theme.primaryText) .padding(.horizontal, Theme.spacing16) ForEach(Array(uniqueVotes(votes).enumerated()), id: \.offset) { _, vote in VoteCard(vote: vote) .padding(.horizontal, Theme.spacing16) } } } private func timelineSection(_ actions: [ActionDto]) -> some View { let displayActions = showAllActions ? actions : Array(actions.prefix(10)) return VStack(alignment: .leading, spacing: 0) { Text("Actions") .font(.headline) .foregroundColor(Theme.primaryText) .padding(.horizontal, Theme.spacing16) .padding(.bottom, Theme.spacing8) ForEach(Array(displayActions.enumerated()), id: \.offset) { idx, action in HStack(alignment: .top, spacing: Theme.spacing12) { VStack(spacing: 0) { Circle() .fill(idx == 0 ? Theme.navy : Theme.hairline) .frame(width: 8, height: 8) if idx < displayActions.count - 1 { Rectangle() .fill(Theme.hairline) .frame(width: 1) .frame(maxHeight: .infinity) } } .frame(width: 8) VStack(alignment: .leading, spacing: 2) { if let date = action.date { Text(date) .font(.caption) .foregroundColor(Theme.secondaryText) } if let chamber = action.chamber { Text(chamber.capitalized) 49 / 316 swift_space/Sources/Views/BillDetailView.swift .font(.caption2.weight(.semibold)) .foregroundColor(Theme.navy) .padding(.horizontal, 6) .padding(.vertical, 2) .background(Theme.navy.opacity(0.1)) .clipShape(RoundedRectangle(cornerRadius: 4)) } Text(action.text) .font(.caption) .foregroundColor(Theme.primaryText) } .padding(.bottom, Theme.spacing12) } .padding(.horizontal, Theme.spacing16) } if !showAllActions && actions.count > 10 { Button("Show all \(actions.count) actions") { withAnimation { showAllActions = true } } .font(.subheadline) .foregroundColor(Theme.navy) .padding(.horizontal, Theme.spacing16) } } } // MARK: - Error private func errorView(_ message: String) -> some View { VStack(spacing: Theme.spacing16) { Image(systemName: "exclamationmark.triangle") .font(.system(size: 48)) .foregroundColor(Theme.secondaryText) Text(message).font(.subheadline).foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await loadDetail() } } .buttonStyle(SecondaryButtonStyle()) .frame(width: 160) } } // MARK: - Actions private func loadDetail() async { isLoading = true errorMessage = nil do { detail = try await APIClient.shared.getBillDetail(billId: billId) } catch { if detail == nil { errorMessage = "Failed to load bill details" } } isLoading = false } private func toggleSave() async { guard var d = detail else { return } do { if d.isSaved { _ = try await APIClient.shared.unsaveBill(billId: billId) d.isSaved = false } else { _ = try await APIClient.shared.saveBill(body: SaveBillDto(billId: billId)) d.isSaved = true } detail = d await accountStore.load() } catch let error as APIError { if case .http(403, _) = error { showPaywall = true } } catch {} } private func ordinal(_ n: Int) -> String { 50 / 316 swift_space/Sources/Views/BillDetailView.swift let s = ["th", "st", "nd", "rd"] let v = n % 100 return "\(n)\(s[(v - 20) % 10 >= 0 && (v - 20) % 10 < 4 ? (v - 20) % 10 : (v < 4 ? v : 0)])" } } struct VoteCard: View { let vote: VoteDto @State private var animateBar = false var body: some View { VStack(alignment: .leading, spacing: Theme.spacing8) { HStack { if let chamber = vote.chamber { Text(chamber.capitalized) .font(.caption.weight(.semibold)) .foregroundColor(Theme.navy) } if let date = vote.date { Text(date) .font(.caption) .foregroundColor(Theme.secondaryText) } } if let question = vote.question { Text(question) .font(.subheadline) .foregroundColor(Theme.primaryText) .lineLimit(2) } if let result = vote.result { Text(result) .font(.caption.weight(.semibold)) .foregroundColor(result.lowercased().contains("passed") || result.lowercased().contains("agreed") ?
 Color.green : Theme.accentRed)

}

// Vote bar

if let yea = vote.yea, let nay = vote.nay {

let total = max(yea + nay, 1)

let yeaFrac = animateBar ? yea / total : 0

GeometryReader { geo in

HStack(spacing: 0) {

Rectangle()

.fill(Color.green.opacity(0.7))

.frame(width: geo.size.width * yeaFrac)

Rectangle()

.fill(Theme.accentRed.opacity(0.7))

}

}

.frame(height: 8)

.clipShape(Capsule())

.onAppear {

withAnimation(.easeOut(duration: 0.6)) {

animateBar = true

}

}

HStack(spacing: Theme.spacing8) {

Text("Yea \(intOrDash(vote.yea))")

Text("\u{00B7} Nay \(intOrDash(vote.nay))")

Text("\u{00B7} Present \(intOrDash(vote.present))")

Text("\u{00B7} Not Voting \(intOrDash(vote.notVoting))")

}

.font(.caption2)

.foregroundColor(Theme.secondaryText)

}

if let chamber = vote.chamber,

let congress = vote.congress, let session = vote.session, let roll = vote.rollNumber { NavigationLink { RollCallView( chamber: chamber, 51 / 316 swift_space/Sources/Views/BillDetailView.swift congress: Int(congress), session: Int(session), rollNumber: Int(roll), question: vote.question, result: vote.result, date: vote.date ) } label: { HStack(spacing: 6) { Image(systemName: "person.3.fill") Text("See how everyone voted") Spacer() Image(systemName: "chevron.right") .font(.caption2) } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) .padding(.top, Theme.spacing4) } } else if let url = vote.url, let voteUrl = URL(string: url) { Link("View roll call", destination: voteUrl) .font(.caption) .foregroundColor(Theme.navy) } } .cardStyle() } private func intOrDash(_ val: Double?) -> String { guard let val else { return "\u{2014}" } return "\(Int(val))" } } 