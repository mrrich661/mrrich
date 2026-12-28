 import SwiftUI import Charts import UIKit /// Take Action composer: drafts an email and an X post from the lawmaker's real record, /// compares against the chamber average or another member, and attaches the comparison chart.

struct TakeActionView: View {

let profile: CivicMemberProfile

@Environment(\.dismiss) private var dismiss

@Environment(\.openURL) private var openURL

@State private var emailText = ""

@State private var postText = ""

@State private var compareQuery = ""

@State private var compareMatches: [CivicMemberSummary] = []

@State private var other: CivicMemberProfile?

@State private var chartImage: UIImage?

@State private var copied = false

@State private var tone = "Polite"

@State private var includeHandle = false

@State private var handle = ""

@FocusState private var handleFocused: Bool

@FocusState private var compareFocused: Bool

private struct Bar: Identifiable { let id = UUID(); let name: String; let pct: Double; let color: Color } var body: some View { ScrollView { VStack(alignment: .leading, spacing: Theme.spacing12) { Text("Drafted from \(profile.name)’s real voting record. Edit anything before you send.") .font(.subheadline).foregroundStyle(Theme.secondaryText) Picker("Draft tone", selection: $tone) { ForEach(["Polite", "Firm", "Short"], id: \.self) { Text($0).tag($0) } }.pickerStyle(.segmented) compareCard emailCard postCard } .padding(Theme.spacing16) } .background(Theme.background) .navigationTitle("Take Action") .navigationBarTitleDisplayMode(.inline) .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } } .onAppear { draft(); renderChart() } .onChange(of: tone) { draft() } 77 / 316 swift_space/Sources/Views/Civic/TakeActionView.swift .onChange(of: other?.bioguideId) { draft(); renderChart() } .task(id: compareQuery) { try? await Task.sleep(for: .milliseconds(300)) let q = compareQuery.trimmingCharacters(in: .whitespaces) compareMatches = q.isEmpty ? [] : ((try? await APIClient.shared.civicMemberSearch(q)) ?? []) } } // MARK: Comparison private var bars: [Bar] { let a = profile.attendance var out = [Bar(name: profile.name, pct: a.attendancePct ?? 0, color: a.isBelowAverage ? Theme.libertyRed : Them e.passedGreen)] if let o = other, let pct = o.attendance.attendancePct { out.append(Bar(name: o.name, pct: pct, color: Theme.civicBlue)) } else if let avg = a.chamberAveragePct { out.append(Bar(name: "\(profile.chamberName) average", pct: avg, color: Theme.gold)) } return out } private var comparisonChart: some View { VStack(alignment: .leading, spacing: 8) { Text("Votes attended this session").font(.headline).foregroundStyle(.white) Chart(bars) { b in BarMark(x: .value("Attendance", b.pct), y: .value("Member", b.name)) .foregroundStyle(b.color) .annotation(position: .trailing) { Text("\(b.pct.formatted())%").font(.caption.bold()).foregroundSt yle(.white) } } .chartXScale(domain: 0...110) .chartXAxis(.hidden) .chartYAxis { AxisMarks { _ in AxisValueLabel().foregroundStyle(.white) } } .frame(height: 120) Text("Source: Congress.gov roll-call votes · Follow Congress").font(.caption2).foregroundStyle(.white.opaci ty(0.7)) } .padding(16) .frame(maxWidth: .infinity) .background(Color(hex: "1C2D5A")) } private var compareCard: some View { VStack(alignment: .leading, spacing: 8) { Text("Comparison chart").font(.headline) comparisonChart.clipShape(RoundedRectangle(cornerRadius: 10)) HStack { Text(other == nil ? "Comparing with the \(profile.chamberName) average" : "Comparing with \(other!.name )") .font(.caption).foregroundStyle(Theme.secondaryText) Spacer() if other != nil { Button("Use average") { other = nil }.font(.caption) } } TextField("Compare with another member…", text: $compareQuery).focused($compareFocused) .padding().background(Theme.background, in: RoundedRectangle(cornerRadius: 10)) .contentShape(Rectangle()).onTapGesture { compareFocused = true } ForEach(compareMatches.prefix(5)) { m in Button { compareQuery = "" compareMatches = [] if let id = m.bioguideId { Task { other = try? await APIClient.shared.civicMember(id) } } } label: { Text("\(m.displayName) · \(m.state ?? "")").font(.subheadline) } } } .cardStyle() } // MARK: Email private var emailCard: some View { VStack(alignment: .leading, spacing: 8) { Text("Email").font(.headline) TextEditor(text: $emailText).frame(minHeight: 180).scrollContentBackground(.hidden) 78 / 316 swift_space/Sources/Views/Civic/TakeActionView.swift .padding(6).background(Theme.background, in: RoundedRectangle(cornerRadius: 8)) Button { UIPasteboard.general.string = emailText copied = true if let form = profile.contactFormUrl, let url = URL(string: form) { openURL(url) } } label: { Label(copied ? "Copied — paste into the form" : "Send email", systemImage: "envelope") } .buttonStyle(PrimaryButtonStyle()) Button("Open pre-filled email in Mail") { var url = URLComponents(string: "mailto:")!

url.queryItems = [URLQueryItem(name: "subject", value: "Your roll-call attendance"), URLQueryItem(name:
 "body", value: emailText)]

if let url = url.url { openURL(url) }

}

Text("Members of Congress take email through their official contact form. Your message is copied, then the form opens.") .font(.caption2).foregroundStyle(Theme.secondaryText) } .cardStyle() } // MARK: X post private var postCard: some View { VStack(alignment: .leading, spacing: 8) { Text("Post on X").font(.headline) Toggle("Include @handle", isOn: $includeHandle) if includeHandle { TextField("Verified X handle (optional)", text: $handle).focused($handleFocused).textInputAutocapitaliz ation(.never) .padding().background(Theme.background, in: RoundedRectangle(cornerRadius: 10)) .contentShape(Rectangle()).onTapGesture { handleFocused = true } } TextEditor(text: $postText).frame(minHeight: 110).scrollContentBackground(.hidden) .padding(6).background(Theme.background, in: RoundedRectangle(cornerRadius: 8)) Text("\(postText.count) / 280").font(.caption2).foregroundStyle(postText.count > 280 ? Theme.libertyRed : T heme.secondaryText) if let img = chartImage { ShareLink(item: Image(uiImage: img), message: Text(finalPost), preview: SharePreview("Attendance comparison", image: Image(uiImage: img))) { Label("Create X post with chart", systemImage: "photo.badge.plus") } .buttonStyle(RedButtonStyle()) } Button { var c = URLComponents(string: "https://x.com/intent/post")!

c.queryItems = [URLQueryItem(name: "text", value: finalPost)] if let url = c.url { openURL(url) } } label: { Label("Text-only post", systemImage: "square.and.pencil") } .buttonStyle(SecondaryButtonStyle()) Text("Choose X in the share sheet to post with the chart attached. Text-only opens your X app with the post  filled in. You press Post.") .font(.caption2).foregroundStyle(Theme.secondaryText) } .cardStyle() } // MARK: Drafting private var finalPost: String { let clean = handle.filter { $0.isLetter || $0.isNumber || $0 == "_" } return (includeHandle && !clean.isEmpty ? "@\(clean) " : "") + postText } private func draft() { let a = profile.attendance let title = "\(profile.title) \(profile.lastName)" let compareName = other?.name ?? "the \(profile.chamberName) average" let comparePct = other?.attendance.attendancePct ?? a.chamberAveragePct guard a.ready, let pct = a.attendancePct else { emailText = "Dear \(title),\n\n[Your message]\n\nSincerely,\n[Your name]\n[Your address]" postText = "" return } let below = comparePct.map { pct < $0 } ?? false emailText = """ Dear \(title), 79 / 316 swift_space/Sources/Views/Civic/TakeActionView.swift As your constituent, I looked at your voting record for this session of Congress. You voted on \(a.voted ?? 0) of \(a.totalVotes ?? 0) roll calls (\(pct.formatted())%) and missed \(a.missed ?? 0). \(comparePct.map { "For comparis on, \(compareName) is \($0.formatted())%." } ?? "") \(below ? "I expect you to be present and vote on behalf of the people you represent. Please explain the missed  votes and commit to showing up." : "Thank you for showing up for your constituents. Please keep it up.") Sincerely, [Your name] [Your address] """ if tone == "Polite" { emailText = "Dear \(title),\n\nI noticed your recorded-vote participation is \(pct.formatted())%. Could you  please explain the missed votes and your plans to represent our community?\n\nThank you,\n[Your name]\n[Your address] " } else if tone == "Short" { emailText = "Dear \(title), please explain your \(a.missed ?? 0) missed roll calls this session.\n[Your nam e and address]" } postText = "\(title) (\(profile.party)-\(profile.state)) voted on \(pct.formatted())% of roll calls this sessio n" + (comparePct.map { " vs. \(compareName) at \($0.formatted())%" } ?? "") + ". Missed \(a.missed ?? 0) votes. " + (below ? "Show up for the people you represent. " : "") + "#FollowCongress" } @MainActor private func renderChart() { let renderer = ImageRenderer(content: comparisonChart.frame(width: 360)) renderer.scale = 3 chartImage = renderer.uiImage } } 