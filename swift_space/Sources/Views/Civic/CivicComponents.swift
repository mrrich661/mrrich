 import SwiftUI import Charts // Shared building blocks for the civic redesign.

enum CivicFormat {

private static let iso: DateFormatter = {

let f = DateFormatter()

f.calendar = Calendar(identifier: .gregorian)

f.locale = Locale(identifier: "en_US_POSIX")

f.timeZone = TimeZone(identifier: "America/New_York")

f.dateFormat = "yyyy-MM-dd"

return f

}()

static func date(_ s: String?) -> Date? {

guard let s, s.count >= 10 else { return nil }

return iso.date(from: String(s.prefix(10)))

}

static func display(_ s: String?, _ style: Date.FormatStyle = .dateTime.month(.abbreviated).day().year()) -> String  { guard let d = date(s) else { return s ?? "" } var st = style st.timeZone = TimeZone(identifier: "America/New_York") ?? .current return d.formatted(st) } static func short(_ s: String?) -> String { display(s, .dateTime.month(.abbreviated).day()) } static func money(_ n: Double) -> String { let a = abs(n) if a >= 1e12 { return String(format: "$%.2f trillion", n / 1e12) } if a >= 1e9 { return String(format: "$%.1f billion", n / 1e9) } return dollars(n) } static func dollars(_ n: Double) -> String { n.formatted(.currency(code: "USD").precision(.fractionLength(0))) } static func pct(_ v: Double?) -> String { guard let v else { return "—" } 55 / 316 swift_space/Sources/Views/Civic/CivicComponents.swift return (v > 0 ? "+" : "") + v.formatted(.number.precision(.fractionLength(0...1))) + "%" } /// First two sentences — keeps "What it means for you" to a short line.

static func brief(_ text: String) -> String {

// Split only at real sentence ends (lowercase/digit/paren + punctuation + space + capital), // so abbreviations like "H.J.Res." or "U.S." are not treated as sentence breaks.

let pattern = #"(?<=[a-z0-9)][.!?])\s+(?=[A-Z])"#

guard let re = try? NSRegularExpression(pattern: pattern) else { return text } let ns = text as NSString var parts: [String] = [], start = 0 for m in re.matches(in: text, range: NSRange(location: 0, length: ns.length)) { parts.append(ns.substring(with: NSRange(location: start, length: m.range.location - start))) start = m.range.location + m.range.length if parts.count == 2 { break } } if parts.count < 2 { parts.append(ns.substring(from: start)) } let out = parts.prefix(2).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines) return out.count < 40 ? text : out } } /// Color-coded attendance ring: green ≥ 95, gold ≥ 85, red below.

struct AttendanceRing: View {

let pct: Double?

var size: CGFloat = 44

var color: Color? = nil

private var tint: Color {

if let color { return color }

guard let pct else { return Theme.hairline }

return pct >= 95 ? Theme.passedGreen : pct >= 85 ? Theme.gold : Theme.libertyRed } var body: some View { ZStack { Circle().stroke(Theme.hairline, lineWidth: size / 9) Circle() .trim(from: 0, to: CGFloat((pct ?? 0) / 100)) .stroke(tint, style: StrokeStyle(lineWidth: size / 9, lineCap: .round)) .rotationEffect(.degrees(-90)) Text(pct.map { "\(Int($0.rounded()))" } ?? "–") .font(.system(size: size / 3.6, weight: .bold)) .foregroundStyle(Theme.primaryText) } .frame(width: size, height: size) .accessibilityLabel(pct.map { "Attendance \(Int($0)) percent" } ?? "Attendance unknown") } } struct CivicBadge: View { let text: String var color: Color = Theme.passedGreen var body: some View { Text(text) .font(.caption.weight(.semibold)) .padding(.horizontal, 10).padding(.vertical, 4) .foregroundStyle(color) .background(color.opacity(0.14), in: Capsule()) } } struct SectionHeader: View { let title: String var body: some View { Text(title) .font(.title3.weight(.bold)) .foregroundStyle(Theme.navy) .frame(maxWidth: .infinity, alignment: .leading) .padding(.top, Theme.spacing8) } } struct StatCell: View { let value: String let label: String 56 / 316 swift_space/Sources/Views/Civic/CivicComponents.swift var color: Color = Theme.navy var body: some View { VStack(spacing: 2) { Text(value).font(.title3.weight(.heavy)).foregroundStyle(color).minimumScaleFactor(0.6).lineLimit(1) Text(label.uppercased()).font(.caption2).foregroundStyle(Theme.secondaryText).multilineTextAlignment(.cente r) } .frame(maxWidth: .infinity) } } struct MemberAvatar: View { let url: String?

var size: CGFloat = 44

var body: some View {

AsyncImage(url: url.flatMap(URL.init(string:))) { img in

img.resizable().scaledToFill()

} placeholder: {

Image(systemName: "person.crop.circle.fill").resizable().foregroundStyle(Theme.hairline) } .frame(width: size, height: size) .clipShape(Circle()) } } func partyColor(_ party: String?) -> Color { switch party?.prefix(1) { case "R": return Theme.libertyRed case "D": return Theme.civicBlue default: return Color.purple } } /// "Markets & economy around it": real S&P monthly series 12 months either side.

struct MarketsCard: View {

let markets: CivicMarkets?

var body: some View {

VStack(alignment: .leading, spacing: Theme.spacing8) {

Text("Markets & economy around it").font(.headline)

if let m = markets, m.available, let sp = m.sp500 {

Chart {

ForEach(sp.series) { p in

LineMark(x: .value("Month", p.offset), y: .value("S&P", p.v)) .foregroundStyle(Theme.navy) } RuleMark(x: .value("Signed", 0)).foregroundStyle(Theme.hairline) if let at = sp.atEnactment { PointMark(x: .value("Signed", 0), y: .value("S&P", at)).foregroundStyle(Theme.libertyRed) } } .chartXAxis { AxisMarks(values: [-12, 0, 12]) { v in AxisValueLabel { Text(v.as(Int.self) == 0 ? "signed" : (v.as(Int.self) ?? 0) < 0 ? "−12 mo" : " +12 mo") } } } .chartYScale(domain: .automatic(includesZero: false)) .frame(height: 150) HStack { StatCell(value: CivicFormat.pct(sp.yearBeforePct), label: "S&P 12 mo before") StatCell(value: CivicFormat.pct(sp.yearAfterPct), label: "S&P 12 mo after") } HStack { StatCell(value: CivicFormat.pct(m.inflation?.yearAfterPct), label: "Inflation year after") StatCell(value: m.unemployment?.atEnactment.map { "\($0.formatted())%" } ?? "—", label: "Unemployme nt then") } Text([m.note, m.sources.map { "Sources: " + $0.joined(separator: "; ") }].compactMap { $0 }.joined(sepa rator: " ")) .font(.caption2).foregroundStyle(Theme.secondaryText) } else { Text(markets?.note ?? "No market data for this date.").font(.subheadline).foregroundStyle(Theme.seconda ryText) } } 57 / 316 swift_space/Sources/Views/Civic/CivicComponents.swift .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } } struct LoadingCard: View { var text = "Loading…" var body: some View { HStack(spacing: 8) { ProgressView(); Text(text).foregroundStyle(Theme.secondaryText) } .frame(maxWidth: .infinity, alignment: .leading) .cardStyle() } } 