 import SwiftUI struct ExplorerRollCallView: View { let entry: CivicVoteEntry @State private var record: RollCallDto?

@State private var failure: String?

63 / 316

swift_space/Sources/Views/Civic/ExplorerRollCallView.swift

@State private var filter = "All Votes"

@State private var contact: CongressContact?

private let filters = ["All Votes", "Yea", "Nay", "Missed"]

var body: some View {

ScrollView {

LazyVStack(alignment: .leading, spacing: 12) {

Text(entry.bill ?? entry.question).font(.title2.bold())

Text(entry.question).font(.subheadline)

Picker("Position", selection: $filter) { ForEach(filters, id: \.self) { Text($0).tag($0) } }.pickerStyl e(.segmented) if let record { if !record.available { Text("The official member record is not available yet.") } ForEach(record.members.filter(matches), id: \.self) { member in VStack(alignment: .leading, spacing: 8) { HStack { Text(member.name).font(.headline); Spacer(); Text(member.position).font(.caption.b old()) } Text("\(member.party) · \(member.state)").font(.caption).foregroundStyle(.secondary) Button("Write \(member.name)") { contact = CongressContact(recipient: member.name, chamber: entry.chamber, subject: "Your \(member.position) vote on \(entry.bill ?? entry.question)", contactUrl: entry.contactUrl, detail: "\(entry.date): \(entry.question) — \(member.
position)")

}

if let url = URL(string: entry.contactUrl) { Link("Official portal", destination: url) } }.cardStyle() } } else if let failure { Text(failure); Button("Retry") { Task { await load() } } } else { ProgressView("Loading individual votes…") } }.padding() } .navigationTitle("\(entry.chamberName) roll call \(entry.rollNumber)") .navigationBarTitleDisplayMode(.inline) .task { await load() }.refreshable { await load() } .sheet(item: $contact) { WriteCongressmanSheet(contact: $0) } } private func matches(_ member: MemberVoteDto) -> Bool { let value = member.position.lowercased() switch filter { case "Yea": return ["yea", "yes", "aye"].contains(value) case "Nay": return ["nay", "no"].contains(value) case "Missed": return ["not voting", "absent", "not-voting"].contains(value) default: return true } } private func load() async { do { record = try await APIClient.shared.getRollCall(chamber: entry.chamber, congress: String(entry.congress), s ession: String(entry.session), rollNumber: String(entry.rollNumber), question: entry.question, result: entry.result, d ate: entry.date) failure = nil } catch { failure = error.localizedDescription } } } 