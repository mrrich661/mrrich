 import SwiftUI import os.log private let impactLog = Logger(subsystem: "com.michaelrichardi.followcongress", category: "impact") /// AI-generated "what this means for you" and "what this could mean for markets" analysis.

/// Premium-gated: free users see a teaser and an upgrade call-to-action.

struct ImpactSectionView: View {

let billId: String

var onUnlock: () -> Void

97 / 316

swift_space/Sources/Views/ImpactSectionView.swift

@Environment(AccountStore.self) private var accountStore

@State private var impact: BillImpactDto?

@State private var isLoading = false

@State private var errorMessage: String?

@State private var level: Level = .you

enum Level: String, CaseIterable, Identifiable {

case you = "On You"

case markets = "On Markets"

var id: String { rawValue }

}

var body: some View {

VStack(alignment: .leading, spacing: Theme.spacing12) {

header

if let impact, impact.available {

levelPicker

content(impact)

disclaimer(impact.disclaimer)

} else if isLoading {

loadingState

} else if !accountStore.isPremium {

lockedTeaser

} else if let errorMessage {

failureState(errorMessage)

} else {

generatePrompt

}

}

.padding(Theme.spacing16)

.cardStyle()

.padding(.horizontal, Theme.spacing16)

}

// MARK: - Header

private var header: some View {

HStack(spacing: Theme.spacing8) {

Image(systemName: "sparkles")

.foregroundColor(Theme.accentRed)

Text("Impact Analysis")

.font(.headline)

.foregroundColor(Theme.primaryText)

Spacer()

Text("AI")

.font(.caption2.weight(.bold))

.foregroundColor(.white)

.padding(.horizontal, 6)

.padding(.vertical, 2)

.background(Theme.navy)

.clipShape(Capsule())

}

}

// MARK: - Level picker

private var levelPicker: some View {

Picker("Level", selection: $level) {

ForEach(Level.allCases) { lvl in

Text(lvl.rawValue).tag(lvl)

}

}

.pickerStyle(.segmented)

}

// MARK: - Content

@ViewBuilder

private func content(_ impact: BillImpactDto) -> some View {

switch level {

case .you:

youContent(impact)

case .markets:

marketsContent(impact)

98 / 316

swift_space/Sources/Views/ImpactSectionView.swift

}

}

@ViewBuilder

private func youContent(_ impact: BillImpactDto) -> some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text("How it affects the everyday American") .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) if let summary = impact.personalSummary, !summary.isEmpty { Text(summary) .font(.body) .foregroundColor(Theme.primaryText) } if !impact.everydayExamples.isEmpty { VStack(alignment: .leading, spacing: Theme.spacing8) { ForEach(Array(impact.everydayExamples.enumerated()), id: \.offset) { _, ex in HStack(alignment: .top, spacing: Theme.spacing8) { Image(systemName: "checkmark.circle.fill") .font(.caption) .foregroundColor(Theme.accentRed) .padding(.top, 3) Text(ex) .font(.callout) .foregroundColor(Theme.primaryText) } } } } } } @ViewBuilder private func marketsContent(_ impact: BillImpactDto) -> some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text("Potential market & economic effect") .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) if let market = impact.marketSummary, !market.isEmpty { Text(market) .font(.body) .foregroundColor(Theme.primaryText) } if !impact.sectors.isEmpty { VStack(alignment: .leading, spacing: Theme.spacing8) { ForEach(Array(impact.sectors.enumerated()), id: \.offset) { _, sector in sectorRow(sector) } } } } } private func sectorRow(_ sector: ImpactSectorDto) -> some View { HStack(alignment: .top, spacing: Theme.spacing12) { Image(systemName: directionIcon(sector.direction)) .foregroundColor(directionColor(sector.direction)) .frame(width: 20) .padding(.top, 2) VStack(alignment: .leading, spacing: 2) { Text(sector.sector) .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.primaryText) if !sector.rationale.isEmpty { Text(sector.rationale) .font(.caption) .foregroundColor(Theme.secondaryText) } } } .padding(Theme.spacing12) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.background) .clipShape(RoundedRectangle(cornerRadius: Theme.chipRadius)) } 99 / 316 swift_space/Sources/Views/ImpactSectionView.swift private func directionIcon(_ direction: String) -> String { switch direction { case "positive": return "arrow.up.right.circle.fill" case "negative": return "arrow.down.right.circle.fill" case "mixed": return "arrow.left.and.right.circle.fill" default: return "minus.circle.fill" } } private func directionColor(_ direction: String) -> Color { switch direction { case "positive": return .green case "negative": return Theme.accentRed case "mixed": return .orange default: return Theme.secondaryText } } private func disclaimer(_ text: String) -> some View { Text(text) .font(.caption2) .foregroundColor(Theme.secondaryText) .padding(.top, Theme.spacing4) } // MARK: - States private var loadingState: some View { HStack(spacing: Theme.spacing12) { ProgressView() Text("Analyzing this bill\u{2026}") .font(.subheadline) .foregroundColor(Theme.secondaryText) } .frame(maxWidth: .infinity, alignment: .center) .padding(.vertical, Theme.spacing16) } private var generatePrompt: some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text("Get a plain-English breakdown of how this bill could affect you and the everyday American \u{2014} pl us a deeper look at the potential effect on markets and industry sectors.") .font(.callout) .foregroundColor(Theme.secondaryText) Button { Task { await load() } } label: { HStack { Image(systemName: "sparkles") Text("Analyze This Bill") } } .buttonStyle(PrimaryButtonStyle()) } } private var lockedTeaser: some View { VStack(alignment: .leading, spacing: Theme.spacing12) { HStack(alignment: .top, spacing: Theme.spacing8) { Image(systemName: "lock.fill") .foregroundColor(Theme.navy) .padding(.top, 2) Text("See how this bill affects you and the everyday American \u{2014} and the next level: how it could  move markets and specific industry sectors.") .font(.callout) .foregroundColor(Theme.secondaryText) } Button { onUnlock() } label: { HStack { Image(systemName: "sparkles") Text("Unlock with Premium") } } .buttonStyle(PrimaryButtonStyle()) 100 / 316 swift_space/Sources/Views/ImpactSectionView.swift } } private func failureState(_ message: String) -> some View { VStack(alignment: .leading, spacing: Theme.spacing12) { Text(message) .font(.subheadline) .foregroundColor(Theme.secondaryText) Button("Try Again") { Task { await load() } } .font(.subheadline.weight(.semibold)) .foregroundColor(Theme.navy) } } // MARK: - Loading private func load() async { isLoading = true errorMessage = nil defer { isLoading = false } do { let result = try await APIClient.shared.getImpact(billId: billId) impact = result if result.locked { // User is not premium; show the teaser path.

impact = nil

} else if !result.available {

errorMessage = "The analysis could not be generated right now. Please try again in a moment." } } catch { impactLog.error("Impact load failed: \(String(describing: error))") errorMessage = "Could not load the analysis. Please try again." } } } 