 import SwiftUI /// "Who Showed Up?" — attendance ranking for each chamber, with every name tappable.

struct VotesView: View {

@Environment(\.openURL) private var openURL

@State private var chamber = "all"

@State private var lowestFirst = true

@State private var ranking: CivicRanking?

@State private var query = ""

@State private var matches: [CivicMemberSummary] = []

@State private var failed = false

@State private var explorerTop: CivicVoteEntry?

@State private var writeContact: CongressContact?

var body: some View {

ScrollView {

VStack(alignment: .leading, spacing: Theme.spacing12) {

Picker("Chamber", selection: $chamber) {

Text("All Members").tag("all")

Text("House").tag("house")

Text("Senate").tag("senate")

}

.pickerStyle(.segmented)

MyDelegationBanner()

NavigationLink { LawmakerVotesExplorerView() } label: {

HStack {

VStack(alignment: .leading, spacing: 2) {

Text("Lawmaker Votes Explorer").font(.subheadline.weight(.bold)).foregroundStyle(Theme.navy ) Text("Browse votes by bill or by member, then write your congressman.").font(.caption).fore groundStyle(Theme.secondaryText) } Spacer() Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.secondaryText) } .frame(maxWidth: .infinity, alignment: .leading) 83 / 316 swift_space/Sources/Views/Civic/VotesView.swift .cardStyle() } .buttonStyle(.plain) if let top = explorerTop { LawmakerVotesEntryCard(entry: top, compact: true) { writeContact = CongressContact( recipient: "Your \(top.chamberName) delegation", chamber: top.chamber, subject: top.emailSubject, contactUrl: top.contactUrl, detail: "\(top.question) — \(top.result)") } } if !matches.isEmpty { VStack(spacing: 0) { ForEach(matches.prefix(8)) { m in memberRow(m, rank: nil) } }.cardStyle() } if let r = ranking, r.ready { HStack(spacing: 12) { AttendanceRing(pct: r.chamberAveragePct, size: 64, color: Theme.navy) VStack(alignment: .leading, spacing: 2) { Text(r.chamber == "all" ? "Both chambers" : "\(r.chamber.capitalized) average attendance").
font(.headline)

Text("\(r.rollCalls ?? 0) roll calls · \(r.congress ?? 0)th Congress, session \(r.session ?
? 0)")

.font(.subheadline).foregroundStyle(Theme.secondaryText)

}

}

.frame(maxWidth: .infinity, alignment: .leading)

.cardStyle()

Toggle("Lowest attendance first", isOn: $lowestFirst).font(.subheadline) SectionHeader(title: lowestFirst ? "Lowest Attendance" : "All Members") VStack(spacing: 0) { ForEach(Array(r.members.sorted { lowestFirst ? ($0.attendancePct ?? 101) < ($1.attendancePct ??
 101) : $0.displayName < $1.displayName }.enumerated()), id: \.element.id) { i, m in memberRow(m, rank: i + 1) } } .cardStyle() Text("Counted from every House and Senate roll call (Congress.gov, Senate.gov). Updated \(CivicForm at.display(r.updatedAt)).") .font(.caption2).foregroundStyle(Theme.secondaryText) } else if let r = ranking { LoadingCard(text: r.message ?? "Tallying every roll call…") } else if failed { Text("Rankings are unavailable right now. Pull to refresh.").foregroundStyle(Theme.secondaryText).c ardStyle() } else { LoadingCard(text: "Tallying every roll call…") } } .padding(Theme.spacing16) } .background(Theme.background) .navigationTitle("Who Showed Up?") .navigationBarTitleDisplayMode(.inline) .searchable(text: $query, prompt: "Find your lawmaker by name or state") .navigationDestination(for: String.self) { id in RepProfileView(bioguideId: id) } .sheet(item: $writeContact) { WriteCongressmanSheet(contact: $0) } .task(id: chamber) { await load() } .task(id: query) { try? await Task.sleep(for: .milliseconds(300)) let q = query.trimmingCharacters(in: .whitespaces) matches = q.isEmpty ? [] : ((try? await APIClient.shared.civicMemberSearch(q)) ?? []) } .refreshable { await load() } } @ViewBuilder private func memberRow(_ m: CivicMemberSummary, rank: Int?) -> some View { if let id = m.bioguideId { NavigationLink(value: id) { HStack(spacing: 12) { if let rank { Text("\(rank)").font(.footnote.weight(.bold)).foregroundStyle(Theme.secondaryText).fr ame(width: 24, alignment: .trailing) } if m.attendancePct != nil { AttendanceRing(pct: m.attendancePct) } else { MemberAvatar(url: m.image 84 / 316 swift_space/Sources/Views/Civic/VotesView.swift Url) } VStack(alignment: .leading, spacing: 2) { Text(m.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.primaryText) (Text(m.party ?? "").foregroundColor(partyColor(m.party)) + Text(" · \(m.state ?? "")\(m.distri ct.map { "-\($0)" } ?? "")")) .font(.caption).foregroundStyle(Theme.secondaryText) } Spacer() if let missed = m.missed { VStack(spacing: 0) { Text("\(missed)").font(.headline).foregroundStyle(Theme.libertyRed) Text("missed").font(.caption2).foregroundStyle(Theme.secondaryText) } } else { Image(systemName: "chevron.right").foregroundStyle(Theme.secondaryText) } } .padding(.vertical, 8) } .buttonStyle(.plain) if let pct = m.attendancePct, pct < 85 { HStack { Button { writeContact = CongressContact(recipient: m.displayName, chamber: chamber, subject: "Your roll-call attendance", detail: "\(Int(pct.rounded()))% of recorded votes attended") } label: { Label("Email", systemIm age: "envelope") } Spacer() Button("Post on X") { var url = URLComponents(string: "https://x.com/intent/post")!

url.queryItems = [URLQueryItem(name: "text", value: "\(m.displayName) attended \(Int(pct.rounde d()))% of recorded votes. Constituents deserve an explanation. #FollowCongress")] if let url = url.url { openURL(url) } } }.font(.caption.bold()).padding(.bottom, 8) } Divider() } } private func loadRanking() async throws -> CivicRanking { if chamber != "all" { return try await APIClient.shared.civicRanking(chamber: chamber) } async let house = APIClient.shared.civicRanking(chamber: "house") async let senate = APIClient.shared.civicRanking(chamber: "senate") let (h, s) = try await (house, senate) let members = h.members + s.members let total = members.reduce(0) { $0 + ($1.totalVotes ?? 0) } let voted = members.reduce(0) { $0 + ($1.voted ?? 0) } return CivicRanking(chamber: "all", ready: h.ready && s.ready, message: h.message ?? s.message, congress: h.congress, session: h.session, rollCalls: (h.rollCalls ?? 0) + (s.rollCalls ?? 0), chamberAveragePct: total > 0 ? Double(voted) / Double(total) * 100 : nil, updatedAt: h.updatedAt, members: members) } private func load() async { explorerTop = try? await APIClient.shared.civicVoteExplorer(chamber: chamber, q: nil).entries.first do { ranking = try await loadRanking() failed = false // First build on the server takes a few minutes; poll until ready.

while let r = ranking, !r.ready, !Task.isCancelled {

try await Task.sleep(for: .seconds(15))

ranking = try await loadRanking()

}

} catch is CancellationError {

} catch {

failed = ranking == nil

}

}

}

/// Representative profile.

struct RepProfileView: View {

let bioguideId: String

@Environment(\.openURL) private var openURL

@State private var profile: CivicMemberProfile?

@State private var failed = false

@State private var showAction = false

85 / 316

swift_space/Sources/Views/Civic/VotesView.swift

@State private var attendanceRank: Int?

var body: some View {

ScrollView {

VStack(alignment: .leading, spacing: Theme.spacing12) {

if let p = profile { content(p) }

else if failed { Text("Couldn’t load this profile.").foregroundStyle(Theme.secondaryText).cardStyle() } else { LoadingCard(text: "Loading profile…") } } .padding(Theme.spacing16) } .background(Theme.background) .navigationTitle(profile?.name ?? "") .navigationBarTitleDisplayMode(.inline) .sheet(isPresented: $showAction) { if let p = profile { NavigationStack { TakeActionView(profile: p) } } } .task { do { let p = try await APIClient.shared.civicMember(bioguideId) profile = p if let ranking = try? await APIClient.shared.civicRanking(chamber: p.chamber) { let ordered = ranking.members.sorted { ($0.attendancePct ?? -1) > ($1.attendancePct ?? -1) } attendanceRank = ordered.firstIndex { $0.bioguideId == bioguideId }.map { $0 + 1 } } } catch { failed = true } } } @ViewBuilder private func content(_ p: CivicMemberProfile) -> some View { let a = p.attendance HStack(spacing: 12) { MemberAvatar(url: p.imageUrl, size: 72) VStack(alignment: .leading, spacing: 2) { Text(p.name).font(.title2.weight(.bold)).foregroundStyle(Theme.navy) (Text(p.party).foregroundColor(partyColor(p.party)) + Text(" · \(p.seat) · \(p.chamber == "senate" ? "S enator" : "Representative")\(p.inOfficeSince.map { " since \($0)" } ?? "")")) .font(.subheadline).foregroundStyle(Theme.secondaryText) } } VStack(alignment: .leading, spacing: 8) { HStack(spacing: 14) { AttendanceRing(pct: a.attendancePct, size: 92) VStack(alignment: .leading, spacing: 2) { Text("Attendance").font(.headline) if let attendanceRank { Text("#\(attendanceRank) in \(p.chamberName) participation").font(.caption.
bold()) }

if a.ready {

Text("Voted on \(a.voted ?? 0) of \(a.totalVotes ?? 0) roll calls · missed \(a.missed ?? 0)") Text("Chamber average \(a.chamberAveragePct.map { $0.formatted() } ?? "—")%") } else { Text("Still tallying votes…") } } .font(.subheadline).foregroundStyle(Theme.secondaryText) } if a.isBelowAverage { CivicBadge(text: "Below the chamber average", color: Theme.libertyRed) HStack { Button { showAction = true } label: { Label("Send email", systemImage: "envelope") } .buttonStyle(PrimaryButtonStyle()) Button { showAction = true } label: { Label("Create X post", systemImage: "square.and.pencil") } .buttonStyle(RedButtonStyle()) } } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() HStack { StatCell(value: "\(p.sponsoredThisCongress)", label: "Bills sponsored") StatCell(value: "\(p.sponsoredBecameLaw)", label: "Became law") StatCell(value: a.partyUnityPct.map { "\($0.formatted())%" } ?? "—", label: "Votes with party") } .cardStyle() if let monthly = a.monthly, !monthly.isEmpty { 86 / 316 swift_space/Sources/Views/Civic/VotesView.swift VStack(alignment: .leading, spacing: 6) { Text("Monthly attendance").font(.headline) ForEach(monthly) { m in HStack { Text(CivicFormat.display(m.month + "-01", .dateTime.month(.abbreviated).year(.twoDigits))).font (.caption).frame(width: 56, alignment: .leading) GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(Theme.hairline) Capsule().fill(m.pct >= 95 ? Theme.passedGreen : m.pct >= 85 ? Theme.gold : Theme.liber tyRed) .frame(width: g.size.width * m.pct / 100) } } .frame(height: 10) Text("\(m.pct.formatted())%").font(.caption).frame(width: 44, alignment: .trailing) } } } .cardStyle() } if let votes = a.recentVotes, !votes.isEmpty { VStack(alignment: .leading, spacing: 8) { Text("Recent votes").font(.headline) ForEach(votes, id: \.self) { v in VStack(alignment: .leading, spacing: 2) { HStack { CivicBadge(text: v.position, color: positionColor(v.position)) Text(CivicFormat.display(v.date) + (v.bill.map { " · \($0)" } ?? "")).font(.caption2).foreg roundStyle(Theme.secondaryText) } Text("\(v.question ?? "") — \(v.result ?? "")").font(.caption).foregroundStyle(Theme.secondaryT ext) if let roll = v.roll, let year = Int(v.date.prefix(4)) { let entry = CivicVoteEntry(id: "\(p.chamber)-\(year)-\(roll)", chamber: p.chamber, congress : (year - 1789) / 2 + 1, session: year % 2 == 1 ? 1 : 2, rollNumber: roll, date: v.date, question: v.question ?? "Reco rded vote", result: v.result ?? "", bill: v.bill, contactUrl: p.contactFormUrl ?? "https://www.house.gov/representativ es", emailSubject: "Your vote on \(v.bill ?? "this measure")") NavigationLink("See how everyone voted") { ExplorerRollCallView(entry: entry) } } } } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } HStack { if let form = p.contactFormUrl, let url = URL(string: form) { Button { openURL(url) } label: { Label("Email", systemImage: "envelope") }.buttonStyle(PrimaryButtonSty le()) } Button { showAction = true } label: { Label("Post on X", systemImage: "square.and.pencil") }.buttonStyle(Re dButtonStyle()) if let phone = p.phone, let url = URL(string: "tel:" + phone.filter { $0.isNumber || $0 == "+" }) { Button { openURL(url) } label: { Label("Call", systemImage: "phone") }.buttonStyle(SecondaryButtonStyle ()) } } Link("Congress.gov member record", destination: URL(string: "https://www.congress.gov/member/\(p.bioguideId)")!
)

Link("Official STOCK Act financial disclosures", destination: URL(string: p.chamber == "senate" ? "https://efds earch.senate.gov/search/" : "https://disclosures-clerk.house.gov/FinancialDisclosure")!) if let office = p.office { Text(office + (p.phone.map { " · \($0)" } ?? "")).font(.caption2).foregroundStyle(Theme.secondaryText) } } private func positionColor(_ p: String) -> Color { switch p.lowercased() { case "yea", "aye", "yes": return Theme.passedGreen case "nay", "no": return Theme.libertyRed default: return Theme.secondaryText } } 87 / 316 swift_space/Sources/Views/Civic/VotesView.swift } /// Liberty-red "act now" button.

struct RedButtonStyle: ButtonStyle {

func makeBody(configuration: Configuration) -> some View {

configuration.label

.font(.headline)

.foregroundColor(.white)

.frame(maxWidth: .infinity)

.frame(height: 50)

.background(Theme.libertyRed)

.cornerRadius(Theme.buttonRadius)

.scaleEffect(configuration.isPressed ? 0.97 : 1)

}

}

