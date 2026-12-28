 import SwiftUI /// Daily Feed — "Your 2-minute check on Congress".

struct DailyHomeView: View {

@Environment(AppRouter.self) private var router

@Environment(AccountStore.self) private var accountStore

@AppStorage("civic.streak") private var streak = 0

@AppStorage("civic.lastOpen") private var lastOpen = ""

@State private var brief: CivicBrief?

@State private var today: CivicScheduleToday?

@State private var onThisDay: CivicOnThisDay?

@State private var votes: CivicVoteExplorer?

@State private var writeContact: CongressContact?

@State private var errorMessage: String?

@State private var showPaywall = false

@State private var showSchedule = false

@State private var menuDestination: MenuDestination?

enum MenuDestination: String, Identifiable, Hashable {

case floor, laws, search, saved, settings

var id: String { rawValue }

}

var body: some View {

ScrollView {

VStack(alignment: .leading, spacing: Theme.spacing12) {

header

MyDelegationBanner()

sessionCard

CongressActivityStrip()

HStack {

NavigationLink { LawsView() } label: { Label("Enacted Laws", systemImage: "checkmark.seal").frame(m axWidth: .infinity).cardStyle() } Button { router.selectedTab = .history } label: { Label("1776 to Now", systemImage: "clock.arrow.ci rclepath").frame(maxWidth: .infinity).cardStyle() } }.font(.subheadline.bold()) SectionHeader(title: "Today on the Floor") stories SectionHeader(title: "How your lawmakers voted") lawmakerVotes SectionHeader(title: "On this day") historyCard if !accountStore.isPremium { upsell } } .padding(Theme.spacing16) } .background(Theme.background) .navigationTitle("Daily Feed") .navigationBarTitleDisplayMode(.inline) .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showSchedule = true } label: { Image(systemName: "calendar") } .accessibilityLabel("Congress schedule") } ToolbarItem(placement: .topBarLeading) { Menu { Button { menuDestination = .floor } label: { Label("All floor action", systemImage: "newspaper") } Button { menuDestination = .laws } label: { Label("Laws", systemImage: "checkmark.seal") } Button { menuDestination = .search } label: { Label("Search bills", systemImage: "magnifyingglass")  } Button { menuDestination = .saved } label: { Label("Saved", systemImage: "bookmark") } Button { menuDestination = .settings } label: { Label("Settings", systemImage: "gearshape") } } label: { Image(systemName: "line.3.horizontal") } } } .navigationDestination(isPresented: $showSchedule) { ScheduleView() } .navigationDestination(item: $menuDestination) { dest in switch dest { case .floor: FeedView() case .laws: LawsView() 60 / 316 swift_space/Sources/Views/Civic/DailyHomeView.swift case .search: SearchView() case .saved: SavedView() case .settings: SettingsView() } } .navigationDestination(for: CivicStory.self) { story in BillDetailView(billId: story.billId) } .sheet(isPresented: $showPaywall) { PaywallView(subtitle: "Unlock voting records, Take Action and full history" ) } .sheet(item: $writeContact) { WriteCongressmanSheet(contact: $0) } .task { bumpStreak(); await load() } .refreshable { await load() } .onDisappear { SpeechReader.shared.stop() } } // MARK: Sections private var header: some View { VStack(alignment: .leading, spacing: 6) { Text(Date.now.formatted(.dateTime.weekday(.wide))) .font(.largeTitle.weight(.heavy)).foregroundStyle(.white) Text(Date.now.formatted(.dateTime.month(.wide).day().year())) .font(.title.weight(.heavy)).foregroundStyle(.white) HStack { CivicBadge(text: brief?.dataThrough.map { "Data: \(CivicFormat.short($0))" } ?? "Checking data…") CivicBadge(text: "\u{1F525} \(streak)-day streak", color: Theme.gold) } Text("Your 2-minute check on Congress") .font(.title3).foregroundStyle(.white.opacity(0.8)) }.padding().frame(maxWidth: .infinity, alignment: .leading) .background(Theme.navy, in: RoundedRectangle(cornerRadius: Theme.cardRadius)) } @ViewBuilder private var sessionCard: some View { if let t = today { VStack(alignment: .leading, spacing: 8) { Text(t.headline).font(.headline) Text(t.detail).font(.subheadline).foregroundStyle(Theme.secondaryText) HStack { chamberPill("House", t.house) chamberPill("Senate", t.senate) } if t.lameDuck, let note = t.lameDuckNote { Text(note).font(.caption).foregroundStyle(Theme.secondaryText) } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() .onTapGesture { showSchedule = true } } else { LoadingCard(text: "Checking if Congress is working today…") } } private func chamberPill(_ name: String, _ c: CivicChamberToday) -> some View { CivicBadge(text: c.votedToday ? "\(name) · voting today" : "\(name) · last vote \(CivicFormat.short(c.lastVoteD ate))", color: c.votedToday ? Theme.passedGreen : Theme.secondaryText) } @ViewBuilder private var stories: some View { if let brief { if brief.stories.isEmpty { Text("No floor action in the data yet.").foregroundStyle(Theme.secondaryText).cardStyle() } ForEach(Array(brief.stories.enumerated()), id: \.element.id) { i, s in NavigationLink(value: s) { storyCard(i + 1, s) }.buttonStyle(.plain) } } else if let errorMessage { Text(errorMessage).foregroundStyle(Theme.secondaryText).cardStyle() } else { LoadingCard(text: "Loading today’s stories…") } } 61 / 316 swift_space/Sources/Views/Civic/DailyHomeView.swift private func storyCard(_ n: Int, _ s: CivicStory) -> some View { VStack(alignment: .leading, spacing: 6) { HStack { Text("\(n) · \(s.displayNumber)").font(.caption.weight(.bold)).foregroundStyle(Theme.civicBlue) Spacer() CivicBadge(text: s.status, color: s.eventType == "became_law" ? Theme.passedGreen : s.eventType == "to_ president" ? Theme.civicBlue : Theme.gold) } Text(s.title).font(.headline).foregroundStyle(Theme.primaryText).lineLimit(4) Text(CivicFormat.display(s.actionDate) + (s.sponsor.map { " · \($0)" } ?? "")) .font(.caption).foregroundStyle(Theme.secondaryText) if let m = s.whatItMeans { VStack(alignment: .leading, spacing: 4) { HStack { Text("WHAT IT MEANS FOR YOU").font(.caption2.weight(.bold)).foregroundStyle(Theme.libertyRed) Spacer() let reading = SpeechReader.shared.isSpeaking(s.billId) Button { SpeechReader.shared.toggle(id: s.billId, text: "\(s.title). \(m)") } label: { Label(reading ? "Stop" : "Listen", systemImage: reading ? "stop.circle.fill" : "play.circle .fill") .font(.caption.weight(.semibold)).foregroundStyle(Theme.navy) } .buttonStyle(.borderless) } Text(CivicFormat.brief(m)).font(.subheadline).foregroundStyle(Theme.primaryText) } .padding(10) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.background, in: RoundedRectangle(cornerRadius: 8)) .overlay(alignment: .leading) { Rectangle().fill(Theme.libertyRed).frame(width: 4) } } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } @ViewBuilder private var lawmakerVotes: some View { if let v = votes { if let first = v.entries.first { LawmakerVotesEntryCard(entry: first) { writeContact = CongressContact( recipient: "Your \(first.chamberName) delegation", chamber: first.chamber, subject: first.emailSubject, contactUrl: first.contactUrl, detail: "\(first.question) — \(first.result)") } NavigationLink { LawmakerVotesExplorerView() } label: { HStack { Text("See all lawmaker votes").font(.subheadline.weight(.semibold)) Spacer() Image(systemName: "chevron.right").font(.caption) } .foregroundStyle(Theme.navy) .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } .buttonStyle(.plain) } else { NavigationLink { LawmakerVotesExplorerView() } label: { Text("Explore lawmaker votes").font(.subheadline.weight(.semibold)) .foregroundStyle(Theme.navy).frame(maxWidth: .infinity, alignment: .leading).cardStyle() } .buttonStyle(.plain) } } else { LoadingCard(text: "Loading recent roll-call votes…") } } @ViewBuilder private var historyCard: some View { if let items = onThisDay?.items, !items.isEmpty { ForEach(items.prefix(2)) { x in NavigationLink { LawHistoryDetailView(item: x) } label: { 62 / 316 swift_space/Sources/Views/Civic/DailyHomeView.swift VStack(alignment: .leading, spacing: 6) { CivicBadge(text: "\(x.yearsAgo ?? 0) years ago · \(String(x.year))", color: Theme.gold) Text(x.title).font(.headline).foregroundStyle(Theme.primaryText) if let f = x.forAmericans { Text(f).font(.subheadline).foregroundStyle(Theme.secondaryText) } } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() .overlay(alignment: .leading) { Rectangle().fill(Theme.gold).frame(width: 5) } } .buttonStyle(.plain) } } else if onThisDay != nil { Text("Nothing on record for today.").foregroundStyle(Theme.secondaryText).cardStyle() } else { LoadingCard() } } private var upsell: some View { Button { showPaywall = true } label: { HStack(alignment: .top) { VStack(alignment: .leading, spacing: 4) { Text("Follow Congress Premium").font(.headline) Text("Full voting records, Take Action composer and unlimited history." + priceLine) .font(.subheadline).opacity(0.85) } Spacer() CivicBadge(text: "Premium", color: Theme.gold) } .foregroundStyle(.white) .padding(Theme.spacing16) .background(LinearGradient(colors: [Theme.navy, Color(hex: "2A4180")], startPoint: .topLeading, endPoint: .
bottomTrailing),

in: RoundedRectangle(cornerRadius: Theme.cardRadius))

}

.buttonStyle(.plain)

}

/// Prices come from StoreKit so they always match the App Store.

private var priceLine: String {

let subs = IAPStore.shared.items.filter { $0.kind == .autoRenewable } guard !subs.isEmpty else { return "" } return " " + subs.map { "\($0.displayPrice)/\($0.period ?? "")" }.joined(separator: " or ") + "." } // MARK: Data private func bumpStreak() { let fmt = Date.ISO8601FormatStyle(timeZone: .current).year().month().day() let todayKey = Date.now.formatted(fmt) guard lastOpen != todayKey else { return } let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now)!.formatted(fmt) streak = (lastOpen == yesterday) ? streak + 1 : 1 lastOpen = todayKey } private func load() async { async let b = try? APIClient.shared.civicBrief() async let t = try? APIClient.shared.civicScheduleToday() async let o = try? APIClient.shared.civicOnThisDay() async let v = try? APIClient.shared.civicVoteExplorer(chamber: "house", q: nil) let (rb, rt, ro, rv) = await (b, t, o, v) brief = rb; today = rt; onThisDay = ro; votes = rv errorMessage = rb == nil ? "Stories are unavailable right now. Pull to refresh." : nil } } 