 import Foundation // Models for the public civic endpoints (/api/daily, /api/history, /api/schedule, // /api/members, /api/fiscal). Hand-written (not generated) and prefixed "Civic" // so they never collide with Generated/Models.swift. Fields are optional where the // backend may return null.

// MARK: - Daily brief

struct CivicBrief: Decodable {

let dataThrough: String?

let stories: [CivicStory]

}

struct CivicStory: Decodable, Identifiable, Hashable {

var id: String { billId }

let billId: String

let displayNumber: String

let title: String

let status: String

let eventType: String

let actionDate: String

let actionText: String

let sponsor: String?

let whatItMeans: String?

let url: String

}

// MARK: - Schedule

struct CivicChamberToday: Decodable, Hashable {

let votedToday: Bool

let lastVoteDate: String?

}

struct CivicGlossaryTerm: Decodable, Hashable, Identifiable { var id: String { term } let term: String let meaning: String } struct CivicScheduleToday: Decodable { let date: String let headline: String let detail: String let house: CivicChamberToday let senate: CivicChamberToday let lastConvened: String?

let lameDuck: Bool

let lameDuckNote: String?

let glossary: [CivicGlossaryTerm]

var inSessionToday: Bool { house.votedToday || senate.votedToday } } struct CivicScheduleDay: Decodable, Hashable, Identifiable { var id: String { date } let date: String let status: String // votes | convened | recess | holiday | weekend | upcoming 7 / 316 swift_space/Sources/API/CivicModels.swift let houseVoted: Bool let senateVoted: Bool let convened: Bool let holiday: String?

}

struct CivicScheduleMonth: Decodable {

let month: String

let today: String

let days: [CivicScheduleDay]

let legend: [String: String]

}

// MARK: - History

struct CivicEra: Decodable, Hashable, Identifiable {

let id: String

let label: String

let from: Int

let to: Int

}

struct CivicHistoryItem: Decodable, Hashable, Identifiable {

let id: String

let kind: String // landmark | law

let title: String

let date: String

let year: Int

let congress: Int?

let signedBy: String?

let forAmericans: String?

let lawNumber: String?

let billNumber: String?

let yearsAgo: Int?

}

struct CivicHistorySearch: Decodable {

let landmarks: [CivicHistoryItem]

let laws: [CivicHistoryItem]

let totalLaws: Int?

let coverage: String?

}

struct CivicOnThisDay: Decodable {

let date: String

let exactMatch: Bool

let items: [CivicHistoryItem]

}

struct CivicTally: Decodable, Hashable {

let yea: Int

let nay: Int

let label: String?

}

struct CivicMarketPoint: Decodable, Hashable, Identifiable {

var id: Int { offset }

let offset: Int

let v: Double

}

struct CivicMarkets: Decodable, Hashable {

struct SP: Decodable, Hashable {

let atEnactment: Double?

let yearBeforePct: Double?

let yearAfterPct: Double?

let series: [CivicMarketPoint]

}

struct Inflation: Decodable, Hashable { let yearBeforePct: Double?; let yearAfterPct: Double? } struct Unemployment: Decodable, Hashable { let atEnactment: Double?; let yearAfter: Double? } let available: Bool let note: String?

let sp500: SP?

let inflation: Inflation?

let unemployment: Unemployment?

let sources: [String]?

8 / 316

swift_space/Sources/API/CivicModels.swift

}

struct CivicRecordedVote: Decodable, Hashable {

let date: String

let chamber: String

let text: String

let url: String?

}

/// Detail for both curated landmarks and live Congress.gov public laws.

struct CivicLawDetail: Decodable {

let id: String

let kind: String

let title: String

let date: String

let year: Int

let congress: Int?

let sponsors: [String]?

let signedBy: String?

let house: CivicTally?

let senate: CivicTally?

let whatItDid: String?

let forAmericans: String?

let lawNumber: String?

let billNumber: String?

let cosponsorCount: Int?

let recordedVotes: [CivicRecordedVote]?

let congressGovUrl: String?

let markets: CivicMarkets?

}

// MARK: - Members

struct CivicMemberSummary: Decodable, Hashable, Identifiable { var id: String { bioguideId ?? name } let bioguideId: String?

let name: String

let party: String?

let state: String?

let district: Int?

let imageUrl: String?

let totalVotes: Int?

let voted: Int?

let missed: Int?

let attendancePct: Double?

let partyUnityPct: Double?

/// Congress.gov returns "Last, First"; show "First Last".

var displayName: String {

guard let r = name.range(of: ", ") else { return name }

return "\(name[r.upperBound...]) \(name[..<r.lowerBound])"

}

}

/// Your delegation for a ZIP: 2 senators + the state's House members, with attendance joined.

struct CivicDelegation: Decodable {

let zip: String

let stateCode: String

let stateName: String

let isSplitDistrictZip: Bool

let senators: [CivicMemberSummary]

let representatives: [CivicMemberSummary]

}

// MARK: - Vote explorer

struct CivicVoteEntry: Decodable, Hashable, Identifiable {

let id: String

let chamber: String

let congress: Int

let session: Int

let rollNumber: Int

let date: String

let question: String

let result: String

let bill: String?

9 / 316

swift_space/Sources/API/CivicModels.swift

let contactUrl: String

let emailSubject: String

var chamberName: String { chamber == "senate" ? "Senate" : "House" } } struct CivicVoteExplorer: Decodable { let chamber: String let query: String let count: Int let houseContactUrl: String let senateContactUrl: String let entries: [CivicVoteEntry] } // MARK: - Tax breakdown struct CivicTaxCategory: Decodable, Hashable, Identifiable { var id: String { category } let category: String let share: Double let annual: Double let daily: Double } struct CivicTaxBreakdown: Decodable { let available: Bool let annualTax: Double?

let isEstimate: Bool?

let fiscalYearLabel: String?

let perPersonDeficit: Double?

let categories: [CivicTaxCategory]?

let spendingBills: [CivicSpendingBills.Item]?

let sources: [String]?

}

struct CivicRanking: Decodable {

let chamber: String

let ready: Bool

let message: String?

let congress: Int?

let session: Int?

let rollCalls: Int?

let chamberAveragePct: Double?

let updatedAt: String?

let members: [CivicMemberSummary]

}

struct CivicMemberVote: Decodable, Hashable {

let date: String

let roll: Int?

let question: String?

let result: String?

let position: String

let bill: String?

}

struct CivicMonthly: Decodable, Hashable, Identifiable {

var id: String { month }

let month: String

let pct: Double

let total: Int

}

struct CivicAttendance: Decodable, Hashable {

let ready: Bool

let totalVotes: Int?

let voted: Int?

let missed: Int?

let attendancePct: Double?

let chamberAveragePct: Double?

let partyUnityPct: Double?

let monthly: [CivicMonthly]?

let recentVotes: [CivicMemberVote]?

var isBelowAverage: Bool {

10 / 316

swift_space/Sources/API/CivicModels.swift

guard let a = attendancePct, let avg = chamberAveragePct else { return false } return a < avg - 2 } } struct CivicMemberProfile: Decodable, Identifiable { var id: String { bioguideId } let bioguideId: String let name: String let party: String let state: String let district: Int?

let chamber: String

let imageUrl: String?

let inOfficeSince: Int?

let phone: String?

let office: String?

let website: String?

let contactFormUrl: String?

let sponsoredThisCongress: Int

let sponsoredBecameLaw: Int

let attendance: CivicAttendance

var title: String { chamber == "senate" ? "Senator" : "Rep." } var chamberName: String { chamber == "senate" ? "Senate" : "House" } var lastName: String { let cleaned = name .replacingOccurrences(of: #",?\s+(Jr\.?|Sr\.?|II|III|IV)$"#, with: "", options: .regularExpression) .replacingOccurrences(of: ",", with: "") return cleaned.split(separator: " ").last.map(String.init) ?? name } var seat: String { district.map { "\(state)-\($0)" } ?? state } } // MARK: - Fiscal struct CivicFiscalSummary: Decodable { struct PerPerson: Decodable { let spending: Double; let revenue: Double; let deficit: Double; let population: Int } struct ReceiptLine: Decodable, Identifiable { var id: String { category }; let category: String; let amount: Double ; let share: Double } struct YTD: Decodable { let throughDate: String; let spending: Double; let revenue: Double; let deficit: Double } struct Debt: Decodable { let total: Double; let asOf: String; let perPerson: Double } let available: Bool let fiscalYearLabel: String?

let spending: Double?

let revenue: Double?

let deficit: Double?

let perPerson: PerPerson?

let receipt: [ReceiptLine]?

let yearToDate: YTD?

let nationalDebt: Debt?

let sources: [String]?

}

struct CivicSpendingBills: Decodable {

struct Item: Decodable, Identifiable {

var id: String { billId }

let billId: String

let displayNumber: String

let title: String

let latestAction: String?

let latestActionDate: String?

let becameLaw: Bool

let congressGovUrl: String

}

let items: [Item]

let note: String

}

