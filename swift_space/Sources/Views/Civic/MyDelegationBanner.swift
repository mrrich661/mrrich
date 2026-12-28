 import SwiftUI /// "Your delegation": enter a ZIP once, then always see your 2 senators and your /// representative with attendance rings, each tappable into their full record, plus /// quick Email / X buttons. Self-contained so it can live on both Feed and Votes.

struct MyDelegationBanner: View {

@Environment(\.openURL) private var openURL

@AppStorage("user_saved_zip") private var zip = ""

@State private var draftZip = ""

@State private var delegation: CivicDelegation?

@State private var failed = false

@State private var contact: CongressContact?

@FocusState private var zipFocused: Bool

var body: some View {

VStack(alignment: .leading, spacing: Theme.spacing8) {

HStack {

Label("Your delegation", systemImage: "person.2.fill")

.font(.headline).foregroundStyle(Theme.navy)

Spacer()

if !zip.isEmpty {

Button("Change ZIP") { zip = ""; delegation = nil; failed = false } .font(.caption) } } if zip.isEmpty { zipEntry } else if let d = delegation { if d.isSplitDistrictZip { Text("ZIP \(d.zip) spans more than one House district in \(d.stateName); showing the matching distr icts. Confirm your district using your street address on House.gov.") .font(.caption2).foregroundStyle(Theme.secondaryText) } ForEach(d.senators) { m in memberRow(m, chamber: "senate") } ForEach(d.representatives) { m in memberRow(m, chamber: "house") } } else if failed { Text("Couldn’t find members for that ZIP. ").font(.caption).foregroundStyle(Theme.secondaryText) Button("Try another ZIP") { zip = "" }.font(.caption) } else { LoadingCard(text: "Finding your senators and representative…") } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() .task(id: zip) { await load() } .sheet(item: $contact) { WriteCongressmanSheet(contact: $0) } } private var zipEntry: some View { VStack(alignment: .leading, spacing: 8) { Text("Enter your ZIP code to see your senators and representative.") .font(.subheadline).foregroundStyle(Theme.secondaryText) HStack { TextField("ZIP code", text: $draftZip) .keyboardType(.numberPad) 72 / 316 swift_space/Sources/Views/Civic/MyDelegationBanner.swift .focused($zipFocused) .padding() .background(RoundedRectangle(cornerRadius: 10).fill(Theme.background)) .contentShape(Rectangle()) .onTapGesture { zipFocused = true } Button("Save") { let z = draftZip.filter(\.isNumber) if z.count == 5 { zip = z } } .buttonStyle(.borderedProminent) .tint(Theme.navy) .disabled(draftZip.filter(\.isNumber).count != 5) } } } private func memberRow(_ m: CivicMemberSummary, chamber: String) -> some View { HStack(spacing: 12) { Group { if let id = m.bioguideId { NavigationLink { RepProfileView(bioguideId: id) } label: { rowLabel(m, chamber: chamber) } .buttonStyle(.plain) } else { rowLabel(m, chamber: chamber) } } Spacer(minLength: 4) Button { contact = contactFor(m, chamber: chamber) } label: { Image(systemName: "envelope.fill").foregroundStyle(Theme.navy) } .buttonStyle(.plain) .accessibilityLabel("Email \(m.displayName)") Button { var url = URLComponents(string: "https://x.com/intent/post")!

let record = m.attendancePct.map { " attended \(Int($0.rounded()))% of recorded votes." } ?? ": see the  public voting record." url.queryItems = [URLQueryItem(name: "text", value: m.displayName + record + " #FollowCongress")] if let destination = url.url { openURL(destination) } } label: { Image(systemName: "xmark").font(.caption.weight(.black)) .foregroundStyle(.white).frame(width: 26, height: 26) .background(Color.black, in: RoundedRectangle(cornerRadius: 6)) } .buttonStyle(.plain) .accessibilityLabel("Post about \(m.displayName) on X") } .padding(.vertical, 6) .overlay(alignment: .bottom) { Rectangle().fill(Theme.hairline).frame(height: 1) } } private func rowLabel(_ m: CivicMemberSummary, chamber: String) -> some View { HStack(spacing: 12) { if m.attendancePct != nil { AttendanceRing(pct: m.attendancePct) } else { MemberAvatar(url: m.imageUrl) } VStack(alignment: .leading, spacing: 2) { Text(m.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.primaryText) (Text(chamber == "senate" ? "Senator · " : "Rep. · ") + Text(m.party ?? "").foregroundColor(partyColor(m.party)) + Text(" \(m.state ?? "")\(m.district.map { "-\($0)" } ?? "")")) .font(.caption).foregroundStyle(Theme.secondaryText) } } } private func contactFor(_ m: CivicMemberSummary, chamber: String) -> CongressContact { CongressContact( recipient: (chamber == "senate" ? "Senator " : "Rep. ") + m.displayName, chamber: chamber, subject: "Your work in Congress — a note from a constituent", detail: m.attendancePct.map { "Attendance on roll-call votes: \(Int($0.rounded()))%" } ) } private func load() async { guard !zip.isEmpty else { delegation = nil; return } failed = false do { delegation = try await APIClient.shared.civicMembersByZip(zip) } 73 / 316 swift_space/Sources/Views/Civic/MyDelegationBanner.swift catch { failed = true } } } 