 import SwiftUI struct CongressActivityStrip: View { @State private var activity: SessionActivityDto?

@State private var failure: String?

var body: some View {

VStack(alignment: .leading) {

if let activity {

HStack(alignment: .top) {

ForEach(activity.chambers, id: \.chamber) { chamber in

VStack(alignment: .leading, spacing: 5) {

Text(chamber.chamber.capitalized).font(.headline)

Text("\(Int(chamber.sessionDays)) days met").font(.subheadline) Text("\(Int(chamber.totalVotes)) recorded votes").font(.caption).foregroundStyle(.secondary ) }.frame(maxWidth: .infinity, alignment: .leading).cardStyle() } } } else if let failure { Text(failure).font(.caption).foregroundStyle(.secondary) } else { ProgressView("Checking session activity…") } }.task { do { activity = try await APIClient.shared.getActivity() } catch { failure = error.localizedDescription } } } 59 / 316 swift_space/Sources/Views/Civic/CongressActivityStrip.swift } 