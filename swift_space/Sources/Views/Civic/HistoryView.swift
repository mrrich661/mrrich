 import SwiftUI /// History search 1776 → today: by bill, lawmaker or era, with a draggable timeline.

struct HistoryView: View {

private let thisYear = Calendar.current.component(.year, from: .now) @State private var query = "" @State private var fromYear: Double = 1776 @State private var toYear: Int = Calendar.current.component(.year, from: .now) @State private var eras: [CivicEra] = [] @State private var result: CivicHistorySearch?

@State private var isLoading = false

@State private var offline = false

@State private var searchTask: Task<Void, Never>?

var body: some View {

ScrollView {

VStack(alignment: .leading, spacing: Theme.spacing12) {

timeline

ScrollView(.horizontal, showsIndicators: false) {

64 / 316

swift_space/Sources/Views/Civic/HistoryView.swift

HStack(spacing: 8) {

eraChip("All", 1776, thisYear)

ForEach(eras) { e in eraChip(e.label, e.from, e.to) }

}

}

if offline { Text("Offline curated catalog — live laws unavailable.").font(.caption).foregroundStyle(.s econdary) } results } .padding(Theme.spacing16) } .background(Theme.background) .navigationTitle("History 1776 → Today") .navigationBarTitleDisplayMode(.inline) .searchable(text: $query, prompt: "Search a bill, lawmaker or era…") .onChange(of: query) { schedule() } .task { if eras.isEmpty { eras = (try? await APIClient.shared.civicEras()) ?? CivicOfflineCatalog.eras } if result == nil { await run() } }.refreshable { await run() } } private var timeline: some View { VStack(alignment: .leading, spacing: 6) { HStack { Text("Timeline").font(.headline) Spacer() CivicBadge(text: "\(Int(fromYear)) – \(toYear)", color: Theme.civicBlue) } Slider(value: $fromYear, in: 1776...Double(thisYear), step: 1, onEditingChanged: { editing in if !editing { schedule() } }) .tint(Theme.libertyRed) .onChange(of: fromYear) { toYear = min(thisYear, Int(fromYear) + 24) } HStack { Text("1776"); Spacer(); Text("Drag to jump through time"); Spacer(); Text("Today") } .font(.caption2).foregroundStyle(Theme.secondaryText) } .cardStyle() } private func eraChip(_ label: String, _ from: Int, _ to: Int) -> some View { let on = Int(fromYear) == from && toYear == to return Button { fromYear = Double(from) toYear = to schedule() } label: { Text(label).font(.footnote) .padding(.horizontal, 12).padding(.vertical, 6) .foregroundStyle(on ? .white : Theme.primaryText) .background(on ? Theme.navy : Theme.surface, in: Capsule()) .overlay(Capsule().stroke(Theme.hairline)) } .buttonStyle(.plain) } @ViewBuilder private var results: some View { if isLoading && result == nil { LoadingCard(text: "Searching…") } else if let r = result { let items = r.landmarks + r.laws if items.isEmpty { Text("No matches in \(Int(fromYear))–\(toYear).").foregroundStyle(Theme.secondaryText).cardStyle() } ForEach(items.prefix(40)) { x in NavigationLink { LawHistoryDetailView(item: x) } label: { row(x) }.buttonStyle(.plain) } if let c = r.coverage { Text(c).font(.caption2).foregroundStyle(Theme.secondaryText) } } } private func row(_ x: CivicHistoryItem) -> some View { VStack(alignment: .leading, spacing: 6) { HStack { 65 / 316 swift_space/Sources/Views/Civic/HistoryView.swift CivicBadge(text: String(x.year), color: x.kind == "landmark" ? Theme.gold : Theme.civicBlue) Text(x.kind == "landmark" ? "Landmark" : "Public Law \(x.lawNumber ?? "")").font(.caption2).foregroundS tyle(Theme.secondaryText) } Text(x.title).font(.headline).foregroundStyle(Theme.primaryText).multilineTextAlignment(.leading) Text(x.forAmericans ?? "Signed by \(x.signedBy ?? "—") · \(CivicFormat.display(x.date))") .font(.subheadline).foregroundStyle(Theme.secondaryText).multilineTextAlignment(.leading) } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } /// Debounced search.

private func schedule() {

searchTask?.cancel()

searchTask = Task {

try? await Task.sleep(for: .milliseconds(300))

guard !Task.isCancelled else { return }

await run()

}

}

private func run() async {

isLoading = true

defer { isLoading = false }

if let r = try? await APIClient.shared.civicHistorySearch(q: query, from: Int(fromYear), to: toYear) { result = r offline = false } else { let q = query.trimmingCharacters(in: .whitespaces).lowercased() let matches = CivicOfflineCatalog.history.filter { $0.year >= Int(fromYear) && $0.year <= toYear && (q.isEm pty || [$0.title, $0.forAmericans ?? "", $0.signedBy ?? ""].joined(separator: " ").lowercased().contains(q)) } result = CivicHistorySearch(landmarks: matches, laws: [], totalLaws: 0, coverage: "Bundled landmark referen ce; pull to refresh for live records.") offline = true } } } /// Detail for a landmark act or a live public law: sponsors, who signed it, /// final votes, what it did for Americans, and markets around it.

struct LawHistoryDetailView: View {

let item: CivicHistoryItem

@State private var detail: CivicLawDetail?

@State private var failed = false

var body: some View {

ScrollView {

VStack(alignment: .leading, spacing: Theme.spacing12) {

if let d = detail { content(d) }

else if failed { Text("Couldn’t load this law right now.").foregroundStyle(Theme.secondaryText).cardSty le() } else { LoadingCard(text: "Loading from the public record…") } } .padding(Theme.spacing16) } .background(Theme.background) .onDisappear { SpeechReader.shared.stop() } .navigationTitle(String(item.year)) .navigationBarTitleDisplayMode(.inline) .task { do { detail = item.kind == "landmark" ? try await APIClient.shared.civicLandmark(item.id) : try await APICli ent.shared.civicLaw(item.id) } catch { detail = CivicOfflineCatalog.details.first { $0.id == item.id } failed = detail == nil } } } @ViewBuilder private func content(_ d: CivicLawDetail) -> some View { CivicBadge(text: d.lawNumber.map { "Public Law \($0)" } ?? "\(d.year)\(d.congress.map { " · \($0)th Congress" }  ?? "")", color: d.kind == "landmark" ? Theme.gold : Theme.civicBlue) Text(d.title).font(.title2.weight(.bold)).foregroundStyle(Theme.navy) 66 / 316 swift_space/Sources/Views/Civic/HistoryView.swift VStack(alignment: .leading, spacing: 6) { info("Enacted", CivicFormat.display(d.date)) if let b = d.billNumber { info("Bill", b) } info("Sponsors", (d.sponsors ?? []).joined(separator: "; ") + (d.cosponsorCount.map { $0 > 0 ? " + \($0) co sponsors" : "" } ?? "")) info("Signed by", d.signedBy ?? "—") } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() if d.house != nil || d.senate != nil { VStack(alignment: .leading, spacing: 8) { Text("Final votes").font(.headline) HStack { tally("House", d.house); tally("Senate", d.senate) } let labels = [d.house?.label, d.senate?.label].compactMap { $0 } if !labels.isEmpty { Text(labels.joined(separator: " · ")).font(.caption2).foregroundStyle(Theme.second aryText) } } .cardStyle() } else if let votes = d.recordedVotes { VStack(alignment: .leading, spacing: 8) { Text("Recorded votes").font(.headline) if votes.isEmpty { Text("Passed without a recorded roll call (voice vote or unanimous consent).").font(.subheadline).f oregroundStyle(Theme.secondaryText) } ForEach(votes, id: \.self) { v in VStack(alignment: .leading, spacing: 2) { Text("\(v.chamber) · \(CivicFormat.display(v.date))").font(.subheadline.weight(.semibold)) Text(v.text).font(.caption).foregroundStyle(Theme.secondaryText) } } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } if d.whatItDid != nil || d.forAmericans != nil { VStack(alignment: .leading, spacing: 8) { Text(d.kind == "landmark" ? "What it did" : "What it does (CRS summary)").font(.headline) if let w = d.whatItDid { Text(w).font(.subheadline) } Button { SpeechReader.shared.toggle(id: item.id, text: [d.whatItDid, d.forAmericans].compactMap { $0 }.joine d(separator: ". ")) } label: { Label(SpeechReader.shared.isSpeaking(item.id) ? "Stop" : "Listen", systemImage: SpeechReader .shared.isSpeaking(item.id) ? "stop.circle.fill" : "play.circle.fill") } if let f = d.forAmericans { VStack(alignment: .leading, spacing: 2) { Text("WHAT IT DID FOR AMERICANS").font(.caption2.weight(.bold)).foregroundStyle(Theme.libertyRe d) Text(f).font(.subheadline) } .padding(10) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.background, in: RoundedRectangle(cornerRadius: 8)) } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } MarketsCard(markets: d.markets) if item.kind == "law" { NavigationLink("Read bill details and roll calls") { BillDetailView(billId: item.id) } } if let u = d.congressGovUrl, let url = URL(string: u) { Link("Open on Congress.gov", destination: url).font(.footnote) } } private func info(_ k: String, _ v: String) -> some View { HStack(alignment: .top) { Text(k).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.secondaryText).frame(width: 84, alignmen t: .leading) 67 / 316 swift_space/Sources/Views/Civic/HistoryView.swift Text(v).font(.subheadline) } } private func tally(_ chamber: String, _ t: CivicTally?) -> some View { VStack(spacing: 2) { if let t { (Text("\(t.yea)").foregroundColor(Theme.passedGreen) + Text("–") + Text("\(t.nay)").foregroundColor(The me.libertyRed)) .font(.title2.weight(.heavy)) } else { Text("—").font(.title2.weight(.heavy)) } Text(chamber.uppercased()).font(.caption2).foregroundStyle(Theme.secondaryText) } .frame(maxWidth: .infinity) } } 