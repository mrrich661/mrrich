 import SwiftUI /// Launch mission screen shown once before the main app: states the purpose and the three /// things Follow Congress helps you do, with a gold call-to-action.

struct WelcomeMissionView: View {

var onStart: () -> Void

private struct Pillar: Identifiable {

let id = UUID()

let icon: String

let title: String

let detail: String

}

private let pillars: [Pillar] = [

Pillar(icon: "newspaper.fill", title: "See What Passed Today", detail: "A 2-minute daily brief of every bill and law moving in the House and Senate."), Pillar(icon: "checkmark.seal.fill", title: "Check How Every Lawmaker Voted", detail: "Real roll-call records and attendance for your senators and representative."), Pillar(icon: "envelope.fill", title: "Write Your Congressman Directly", detail: "Draft an email or a post from their actual record and send it in a tap."), ] var body: some View { ZStack { LinearGradient(colors: [Theme.navy, Color(hex: "13224D")], startPoint: .top, endPoint: .bottom) .ignoresSafeArea() ScrollView { VStack(alignment: .leading, spacing: Theme.spacing24) { VStack(alignment: .leading, spacing: 10) { Image(systemName: "building.columns.fill") .font(.system(size: 44, weight: .bold)) .foregroundStyle(Theme.gold) Text("FOLLOW CONGRESS") .font(.subheadline.weight(.heavy)) .tracking(2) .foregroundStyle(.white.opacity(0.75)) Text("IT IS TIME TO HOLD CONGRESS ACCOUNTABLE.") .font(.system(size: 32, weight: .heavy, design: .serif)) .foregroundStyle(.white) .fixedSize(horizontal: false, vertical: true) } .padding(.top, Theme.spacing32) VStack(spacing: Theme.spacing12) { ForEach(pillars) { p in pillarRow(p) } } Spacer(minLength: Theme.spacing24) } .padding(Theme.spacing24) } .safeAreaInset(edge: .bottom) { VStack(spacing: 8) { Button(action: onStart) { 88 / 316 swift_space/Sources/Views/Civic/WelcomeMissionView.swift Text("Start Holding Congress Accountable") .font(.headline.weight(.bold)) .foregroundStyle(Theme.navy) .frame(maxWidth: .infinity) .frame(height: 54) .background(Theme.gold, in: RoundedRectangle(cornerRadius: Theme.buttonRadius)) } Text("Nonpartisan. Built on the public record.") .font(.caption2) .foregroundStyle(.white.opacity(0.6)) } .padding(.horizontal, Theme.spacing24) .padding(.bottom, Theme.spacing16) .background(.ultraThinMaterial.opacity(0.0)) } } } private func pillarRow(_ p: Pillar) -> some View { HStack(alignment: .top, spacing: Theme.spacing16) { Image(systemName: p.icon) .font(.title2.weight(.bold)) .foregroundStyle(Theme.gold) .frame(width: 40, height: 40) .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10)) VStack(alignment: .leading, spacing: 3) { Text(p.title).font(.headline).foregroundStyle(.white) Text(p.detail).font(.subheadline).foregroundStyle(.white.opacity(0.78)) .fixedSize(horizontal: false, vertical: true) } Spacer(minLength: 0) } .frame(maxWidth: .infinity, alignment: .leading) .padding(Theme.spacing16) .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: Theme.cardRadius)) } } 