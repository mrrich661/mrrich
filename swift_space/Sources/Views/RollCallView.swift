 import SwiftUI import os.log private let rollCallLog = Logger(subsystem: "com.michaelrichardi.followcongress", category: "rollcall") /// Full member-by-member roll call for a single recorded vote: who voted which way, /// searchable and filterable by position. Data is official and public /// (House via Congress.gov, Senate via Senate.gov).

struct RollCallView: View {

let chamber: String

let congress: Int

let session: Int

let rollNumber: Int

let question: String?

let result: String?

let date: String?

109 / 316

swift_space/Sources/Views/RollCallView.swift

@State private var rollCall: RollCallDto?

@State private var isLoading = true

@State private var errorMessage: String?

@State private var searchText = ""

@State private var filter: PositionFilter = .all

enum PositionFilter: String, CaseIterable, Identifiable {

case all = "All"

case yea = "Yea"

case nay = "Nay"

case present = "Present"

case notVoting = "Missed"

var id: String { rawValue }

var category: String? {

switch self {

case .all: return nil

case .yea: return "yea"

case .nay: return "nay"

case .present: return "present"

case .notVoting: return "notVoting"

}

}

}

var body: some View {

Group {

if isLoading && rollCall == nil {

ProgressView("Loading roll call\u{2026}")

.frame(maxWidth: .infinity, maxHeight: .infinity)

} else if let rollCall, rollCall.available {

content(rollCall)

} else {

unavailableView

}

}

.navigationTitle("Roll Call")

.navigationBarTitleDisplayMode(.inline)

.background(Theme.background)

.task {

if rollCall == nil { await load() }

}

}

private func content(_ rc: RollCallDto) -> some View {

VStack(spacing: 0) {

summaryHeader(rc)

Picker("Filter", selection: $filter) {

ForEach(PositionFilter.allCases) { f in

Text(label(for: f, rc)).tag(f)

}

}

.pickerStyle(.segmented)

.padding(.horizontal, Theme.spacing16)

.padding(.vertical, Theme.spacing8)

let members = filteredMembers(rc)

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

memberRow(m)

}

.listStyle(.plain)

}

}

.searchable(text: $searchText, prompt: "Search by name")

}

private func summaryHeader(_ rc: RollCallDto) -> some View {

110 / 316

swift_space/Sources/Views/RollCallView.swift

VStack(alignment: .leading, spacing: Theme.spacing8) {

HStack {

Text(rc.chamber.capitalized)

.font(.caption.weight(.bold))

.foregroundColor(.white)

.padding(.horizontal, 8)

.padding(.vertical, 3)

.background(Theme.navy)

.clipShape(Capsule())

if let date = rc.date ?? date {

Text(String(date.prefix(10)))

.font(.caption)

.foregroundColor(Theme.secondaryText)

}

Spacer()

}

if let q = rc.question ?? question, !q.isEmpty {

Text(q)

.font(.subheadline)

.foregroundColor(Theme.primaryText)

.fixedSize(horizontal: false, vertical: true)

}

if let r = rc.result ?? result, !r.isEmpty {

Text(r)

.font(.caption.weight(.semibold))

.foregroundColor(r.lowercased().contains("passed") || r.lowercased().contains("agreed") ? .green :
Theme.accentRed)

}

// Tally bar

let total = max(rc.yea + rc.nay + rc.present + rc.notVoting, 1) GeometryReader { geo in HStack(spacing: 1) { seg(geo.size.width, rc.yea / total, .green) seg(geo.size.width, rc.nay / total, Theme.accentRed) seg(geo.size.width, rc.present / total, .orange) seg(geo.size.width, rc.notVoting / total, Theme.secondaryText) } } .frame(height: 8) .clipShape(Capsule()) HStack(spacing: Theme.spacing12) { tallyLabel("Yea", Int(rc.yea), .green) tallyLabel("Nay", Int(rc.nay), Theme.accentRed) tallyLabel("Present", Int(rc.present), .orange) tallyLabel("Missed", Int(rc.notVoting), Theme.secondaryText) } } .padding(Theme.spacing16) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.surface) } private func seg(_ width: CGFloat, _ frac: Double, _ color: Color) -> some View { Rectangle() .fill(color.opacity(0.8)) .frame(width: max(width * CGFloat(frac), 0)) } private func tallyLabel(_ title: String, _ count: Int, _ color: Color) -> some View { HStack(spacing: 4) { Circle().fill(color).frame(width: 8, height: 8) Text("\(title) \(count)") .font(.caption2) .foregroundColor(Theme.secondaryText) } } private func memberRow(_ m: MemberVoteDto) -> some View { HStack(spacing: Theme.spacing12) { Circle() .fill(categoryColor(m.category)) .frame(width: 10, height: 10) VStack(alignment: .leading, spacing: 2) { Text(m.name) 111 / 316 swift_space/Sources/Views/RollCallView.swift .font(.subheadline.weight(.medium)) .foregroundColor(Theme.primaryText) Text(partyStateLine(m)) .font(.caption) .foregroundColor(Theme.secondaryText) } Spacer() Text(m.position) .font(.caption.weight(.semibold)) .foregroundColor(categoryColor(m.category)) } .padding(.vertical, 2) } private func partyStateLine(_ m: MemberVoteDto) -> String { let party = partyName(m.party) let bits = [party, m.state].filter { !$0.isEmpty } return bits.joined(separator: " \u{00B7} ") } private func partyName(_ code: String) -> String { switch code.uppercased() { case "D": return "Democrat" case "R": return "Republican" case "I", "ID": return "Independent" default: return code } } private func categoryColor(_ category: String) -> Color { switch category { case "yea": return .green case "nay": return Theme.accentRed case "present": return .orange default: return Theme.secondaryText } } private func label(for f: PositionFilter, _ rc: RollCallDto) -> String { switch f { case .all: return "All \(rc.members.count)" case .yea: return "Yea \(Int(rc.yea))" case .nay: return "Nay \(Int(rc.nay))" case .present: return "Present \(Int(rc.present))" case .notVoting: return "Missed \(Int(rc.notVoting))" } } private func filteredMembers(_ rc: RollCallDto) -> [MemberVoteDto] { var members = rc.members if let cat = filter.category { members = members.filter { $0.category == cat } } let q = searchText.trimmingCharacters(in: .whitespaces).lowercased() if !q.isEmpty { members = members.filter { $0.name.lowercased().contains(q) || $0.state.lowercased().contains(q) } } return members } private var unavailableView: some View { VStack(spacing: Theme.spacing12) { Image(systemName: "person.3.sequence") .font(.largeTitle) .foregroundColor(Theme.secondaryText) Text(errorMessage ?? "The member-by-member results aren\u{2019}t available for this vote.") .font(.subheadline) .foregroundColor(Theme.secondaryText) .multilineTextAlignment(.center) .padding(.horizontal, Theme.spacing24) Button("Try Again") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } .frame(maxWidth: .infinity, maxHeight: .infinity) } 112 / 316 swift_space/Sources/Views/RollCallView.swift private func load() async { isLoading = true errorMessage = nil defer { isLoading = false } do { let rc = try await APIClient.shared.getRollCall( chamber: chamber, congress: String(congress), session: String(session), rollNumber: String(rollNumber), question: question, result: result, date: date ) rollCall = rc } catch { rollCallLog.error("Roll call load failed: \(String(describing: error))") errorMessage = "Could not load the roll call. Please try again." } } } 