 import SwiftUI import os.log private let sessionLog = Logger(subsystem: "com.michaelrichardi.followcongress", category: "session-activity") /// "Congress at a glance" — how active each chamber has been this session:

/// days in session, number of recorded votes, and a tap-through to the /// member-by-member attendance scoreboard (who showed up and voted).

/// Data is official and public (House via Congress.gov, Senate via Senate.gov).

struct SessionActivityView: View {

@State private var activity: SessionActivityDto?

@State private var isLoading = true

@State private var errorMessage: String?

var body: some View {

Group {

if isLoading && activity == nil {

118 / 316

swift_space/Sources/Views/SessionActivityView.swift

ProgressView("Loading session activity\u{2026}")

.frame(maxWidth: .infinity, maxHeight: .infinity)

} else if let activity {

content(activity)

} else {

errorView

}

}

.navigationTitle("Congress at a Glance")

.navigationBarTitleDisplayMode(.inline)

.background(Theme.background)

.task {

if activity == nil { await load() }

}

.refreshable { await load() }

}

private func content(_ a: SessionActivityDto) -> some View {

ScrollView {

VStack(spacing: Theme.spacing16) {

Text("\(ordinalCongress(Int(a.congress))) Congress \u{00B7} Session \(Int(a.session))") .font(.caption.weight(.semibold)) .foregroundColor(Theme.secondaryText) .frame(maxWidth: .infinity, alignment: .leading) .padding(.horizontal, Theme.spacing16) .padding(.top, Theme.spacing12) ForEach(orderedChambers(a.chambers), id: \.chamber) { c in chamberCard(c) } Text("Session days count the distinct days each chamber held a recorded (roll-call) vote. Figures updat e daily from official sources.") .font(.caption2) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.leading) .frame(maxWidth: .infinity, alignment: .leading) .padding(.horizontal, Theme.spacing16) .padding(.bottom, Theme.spacing24) } } .background(Theme.background) } private func chamberCard(_ c: ChamberActivityDto) -> some View { NavigationLink { AttendanceView(chamber: c.chamber, chamberTitle: chamberTitle(c.chamber)) } label: { VStack(alignment: .leading, spacing: Theme.spacing12) { HStack { Image(systemName: "building.columns.fill") .foregroundColor(Theme.navy) Text(chamberTitle(c.chamber)) .font(.headline) .foregroundColor(Theme.primaryText) Spacer() Image(systemName: "chevron.right") .font(.caption) .foregroundColor(Theme.hairline) } HStack(spacing: Theme.spacing24) { statBlock(value: "\(Int(c.sessionDays))", label: "Days in\nsession") statBlock(value: "\(Int(c.totalVotes))", label: "Recorded\nvotes") } if let range = dateRange(c) { Text(range) .font(.caption) .foregroundColor(Theme.secondaryText) } HStack(spacing: 6) { Image(systemName: "person.3.fill") .font(.caption2) .foregroundColor(Theme.navy) 119 / 316 swift_space/Sources/Views/SessionActivityView.swift Text(c.attendanceReady ? "See who voted \u{2192}" : "Attendance calculating\u{2026}") .font(.caption.weight(.semibold)) .foregroundColor(Theme.navy) } } .padding(Theme.spacing16) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.surface) .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius)) .overlay( RoundedRectangle(cornerRadius: Theme.cardRadius) .stroke(Theme.hairline, lineWidth: 0.5) ) } .buttonStyle(.plain) .padding(.horizontal, Theme.spacing16) } private func statBlock(value: String, label: String) -> some View { VStack(alignment: .leading, spacing: 2) { Text(value) .font(.system(size: 32, weight: .bold, design: .rounded)) .foregroundColor(Theme.navy) Text(label) .font(.caption2) .foregroundColor(Theme.secondaryText) .fixedSize(horizontal: false, vertical: true) } } private var errorView: some View { VStack(spacing: Theme.spacing12) { Image(systemName: "chart.bar.xaxis") .font(.largeTitle) .foregroundColor(Theme.secondaryText) Text(errorMessage ?? "Session activity isn\u{2019}t available right now.") .font(.subheadline) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) .padding(.horizontal, Theme.spacing24) Button("Try Again") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } .frame(maxWidth: .infinity, maxHeight: .infinity) } private func orderedChambers(_ chambers: [ChamberActivityDto]) -> [ChamberActivityDto] { let order = ["house", "senate"] return chambers.sorted { a, b in (order.firstIndex(of: a.chamber.lowercased()) ?? 9) < (order.firstIndex(of: b.chamber.lowercased()) ?? 9) } } private func chamberTitle(_ chamber: String) -> String { switch chamber.lowercased() { case "house": return "House of Representatives" case "senate": return "Senate" default: return chamber.capitalized } } private func dateRange(_ c: ChamberActivityDto) -> String? { guard let first = c.firstDate, let last = c.lastDate else { return nil } let f = shortDate(first) let l = shortDate(last) if f == l { return f } return "\(f) \u{2013} \(l)" } private func shortDate(_ iso: String) -> String { let inF = DateFormatter() inF.dateFormat = "yyyy-MM-dd" guard let d = inF.date(from: String(iso.prefix(10))) else { return String(iso.prefix(10)) } let out = DateFormatter() out.dateFormat = "MMM d, yyyy" 120 / 316 swift_space/Sources/Views/SessionActivityView.swift return out.string(from: d) } private func ordinalCongress(_ n: Int) -> String { let suffix: String switch n % 100 { case 11, 12, 13: suffix = "th" default:

switch n % 10 {

case 1: suffix = "st"

case 2: suffix = "nd"

case 3: suffix = "rd"

default: suffix = "th"

}

}

return "\(n)\(suffix)"

}

private func load() async {

isLoading = true

errorMessage = nil

defer { isLoading = false }

do {

activity = try await APIClient.shared.getActivity()

} catch {

sessionLog.error("Session activity load failed: \(String(describing: error))") errorMessage = "Could not load session activity. Please try again." } } } /// Per-chamber attendance scoreboard: every member with how many recorded votes /// they voted on, out of the total, plus a participation percentage.

struct AttendanceView: View {

let chamber: String

let chamberTitle: String

@State private var attendance: AttendanceDto?

@State private var isLoading = true

@State private var errorMessage: String?

@State private var searchText = ""

@State private var sort: SortOption = .participation

enum SortOption: String, CaseIterable, Identifiable {

case participation = "Participation"

case name = "Name"

var id: String { rawValue }

}

var body: some View {

Group {

if isLoading && attendance == nil {

ProgressView("Loading attendance\u{2026}")

.frame(maxWidth: .infinity, maxHeight: .infinity)

} else if let attendance {

if attendance.ready && !attendance.members.isEmpty {

content(attendance)

} else {

calculatingView

}

} else {

errorViewBody

}

}

.navigationTitle("Attendance")

.navigationBarTitleDisplayMode(.inline)

.background(Theme.background)

.task {

if attendance == nil { await load() }

}

}

private func content(_ a: AttendanceDto) -> some View {

VStack(spacing: 0) {

header(a)

Picker("Sort", selection: $sort) {

121 / 316

swift_space/Sources/Views/SessionActivityView.swift

ForEach(SortOption.allCases) { s in

Text(s.rawValue).tag(s)

}

}

.pickerStyle(.segmented)

.padding(.horizontal, Theme.spacing16)

.padding(.vertical, Theme.spacing8)

let members = filteredSortedMembers(a)

if members.isEmpty {

VStack(spacing: Theme.spacing8) {

Image(systemName: "magnifyingglass")

.font(.title)

.foregroundColor(Theme.secondaryText)

Text("No members match.")

.foregroundColor(Theme.secondaryText)

}

.frame(maxWidth: .infinity, maxHeight: .infinity)

} else {

List(Array(members.enumerated()), id: \.offset) { _, m in

memberRow(m, total: Int(a.totalVotes))

}

.listStyle(.plain)

}

}

.searchable(text: $searchText, prompt: "Search by name or state") } private func header(_ a: AttendanceDto) -> some View { VStack(alignment: .leading, spacing: Theme.spacing8) { Text(chamberTitle) .font(.headline) .foregroundColor(Theme.primaryText) HStack(spacing: Theme.spacing16) { Label("\(a.members.count) members", systemImage: "person.3.fill") Label("\(Int(a.totalVotes)) votes", systemImage: "checklist") } .font(.caption) .foregroundColor(Theme.secondaryText) Text("Participation = recorded votes a member voted on, out of \(Int(a.totalVotes)) this session.") .font(.caption2) .foregroundColor(Theme.secondaryText) .fixedSize(horizontal: false, vertical: true) } .padding(Theme.spacing16) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.surface) } private func memberRow(_ m: AttendanceMemberDto, total: Int) -> some View { let voted = Int(m.voted) let denom = max(total, 1) let pct = Double(voted) / Double(denom) return HStack(spacing: Theme.spacing12) { VStack(alignment: .leading, spacing: 2) { Text(m.name) .font(.subheadline.weight(.medium)) .foregroundColor(Theme.primaryText) Text(partyStateLine(m)) .font(.caption) .foregroundColor(Theme.secondaryText) GeometryReader { geo in ZStack(alignment: .leading) { Capsule().fill(Theme.hairline.opacity(0.4)) Capsule() .fill(pctColor(pct)) .frame(width: max(geo.size.width * CGFloat(pct), 2)) } } .frame(height: 5) .padding(.top, 2) } Spacer() VStack(alignment: .trailing, spacing: 2) { Text("\(Int((pct * 100).rounded()))%") .font(.subheadline.weight(.bold)) 122 / 316 swift_space/Sources/Views/SessionActivityView.swift .foregroundColor(pctColor(pct)) Text("\(voted)/\(total)") .font(.caption2) .foregroundColor(Theme.secondaryText) } } .padding(.vertical, 4) } private func partyStateLine(_ m: AttendanceMemberDto) -> String { let party = partyName(m.party) let bits = [party, m.state].filter { !$0.isEmpty } return bits.joined(separator: " \u{00B7} ") } private func partyName(_ code: String) -> String { switch code.uppercased() { case "D", "DEM", "DEMOCRAT": return "Democrat" case "R", "REP", "REPUBLICAN": return "Republican" case "I", "ID", "IND", "INDEPENDENT": return "Independent" case "": return "" default: return code } } private func pctColor(_ pct: Double) -> Color { if pct >= 0.9 { return .green } if pct >= 0.75 { return Theme.navy } if pct >= 0.5 { return .orange } return Theme.accentRed } private func filteredSortedMembers(_ a: AttendanceDto) -> [AttendanceMemberDto] { var members = a.members let q = searchText.trimmingCharacters(in: .whitespaces).lowercased() if !q.isEmpty { members = members.filter { $0.name.lowercased().contains(q) || $0.state.lowercased().contains(q) } } switch sort { case .participation:

members.sort { $0.voted > $1.voted }

case .name:

members.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending } } return members } private var calculatingView: some View { VStack(spacing: Theme.spacing12) { ProgressView() Text("Calculating attendance\u{2026}") .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.primaryText) Text("We\u{2019}re tallying every recorded vote for the \(chamberTitle). This can take a minute or two the first time, then it\u{2019}s saved. Pull to refresh or check back shortly.") .font(.caption) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) .padding(.horizontal, Theme.spacing24) Button("Refresh") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } .frame(maxWidth: .infinity, maxHeight: .infinity) .background(Theme.background) } private var errorViewBody: some View { VStack(spacing: Theme.spacing12) { Image(systemName: "person.3.sequence") .font(.largeTitle) .foregroundColor(Theme.secondaryText) Text(errorMessage ?? "Attendance isn\u{2019}t available right now.") .font(.subheadline) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) 123 / 316 swift_space/Sources/Views/SessionActivityView.swift .padding(.horizontal, Theme.spacing24) Button("Try Again") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } .frame(maxWidth: .infinity, maxHeight: .infinity) } private func load() async { isLoading = true errorMessage = nil defer { isLoading = false } do { attendance = try await APIClient.shared.getAttendance(chamber: chamber) } catch { sessionLog.error("Attendance load failed: \(String(describing: error))") errorMessage = "Could not load attendance. Please try again." } } } 