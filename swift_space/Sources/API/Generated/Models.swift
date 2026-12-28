 import Foundation /// Fallback for schema fragments the generator cannot type precisely.

enum JSONValue: Codable, Hashable {

case string(String)

case number(Double)

case bool(Bool)

case object([String: JSONValue])

case array([JSONValue])

case null

init(from decoder: Decoder) throws {

let container = try decoder.singleValueContainer()

if container.decodeNil() { self = .null }

else if let value = try? container.decode(Bool.self) { self = .bool(value) } else if let value = try? container.decode(Double.self) { self = .number(value) } else if let value = try? container.decode(String.self) { self = .string(value) } else if let value = try? container.decode([String: JSONValue].self) { self = .object(value) } else if let value = try? container.decode([JSONValue].self) { self = .array(value) } else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value") } } func encode(to encoder: Encoder) throws { var container = encoder.singleValueContainer() switch self { case .string(let value): try container.encode(value) case .number(let value): try container.encode(value) case .bool(let value): try container.encode(value) case .object(let value): try container.encode(value) case .array(let value): try container.encode(value) case .null: try container.encodeNil() } } } struct AccountDto: Codable, Hashable { var isPremium: Bool var savedCount: Double var savedLimit: Double?

var digestEmail: String?

18 / 316

swift_space/Sources/API/Generated/Models.swift

var digestEnabled: Bool

var pushAlertsEnabled: Bool

}

struct ActionDto: Codable, Hashable {

var date: String?

var text: String

var chamber: String?

}

struct AttendanceDto: Codable, Hashable {

var chamber: String

var congress: Double

var session: Double

var ready: Bool

var totalVotes: Double

var attendanceAt: String?

var members: [AttendanceMemberDto]

}

struct AttendanceMemberDto: Codable, Hashable {

var bioguideId: String?

var name: String

var party: String

var state: String

var appeared: Double

var voted: Double

}

struct AuthResponseDto: Codable, Hashable {

var token: String

var user: UserDto

}

struct BillDetailDto: Codable, Hashable {

var billId: String

var congress: Double

var billType: String

var billNumber: Double

var displayNumber: String

var title: String

var summary: String?

var citizenSummary: String?

var summaryDate: String?

var introducedDate: String?

var sponsor: JSONValue?

var cosponsorCount: Double

var latestActionDate: String?

var latestActionText: String?

var actions: [ActionDto]

var votes: [VoteDto]

var lawNumber: String?

var congressGovUrl: String

var textUrl: String

var isSaved: Bool

}

struct BillImpactDto: Codable, Hashable {

var locked: Bool

var available: Bool

var personalSummary: String?

var everydayExamples: [String]

var marketSummary: String?

var sectors: [ImpactSectorDto]

var generatedAt: String?

var disclaimer: String

}

struct BillSummaryDto: Codable, Hashable {

var billId: String

var congress: Double

var billType: String

var billNumber: Double

var displayNumber: String

var title: String

var sponsor: JSONValue?

19 / 316

swift_space/Sources/API/Generated/Models.swift

var latestActionDate: String?

var latestActionText: String?

var lawNumber: String?

}

struct BillingConfigDto: Codable, Hashable {

var enabled: Bool

var mode: String

var monthlyPrice: String

var yearlyPrice: String

}

struct ChamberActivityDto: Codable, Hashable {

var chamber: String

var congress: Double

var session: Double

var totalVotes: Double

var sessionDays: Double

var firstDate: String?

var lastDate: String?

var attendanceReady: Bool

var attendanceAt: String?

}

struct ChangePasswordDto: Codable, Hashable {

var currentPassword: String

var newPassword: String

}

struct CheckoutUrlDto: Codable, Hashable {

var url: String

}

struct CitizenImpactDto: Codable, Hashable {

var available: Bool

var paragraph: String?

var generatedAt: String?

var disclaimer: String

}

struct CivicChamberTodayDto: Codable, Hashable {

var votedToday: Bool

var lastVoteDate: String?

}

struct CivicDayDto: Codable, Hashable {

var date: String

var status: String

var houseVoted: Bool

var senateVoted: Bool

var convened: Bool

var holiday: String?

}

struct CivicEraDto: Codable, Hashable {

var id: String

var label: String

var from: Double

var to: Double

}

struct CivicGlossaryDto: Codable, Hashable {

var term: String

var meaning: String

}

struct CivicLawDto: Codable, Hashable {

var id: String

var kind: String

var title: String

var date: String

var year: Double

var congress: Double?

var sponsors: [String]?

var signedBy: String?

var house: JSONValue?

20 / 316

swift_space/Sources/API/Generated/Models.swift

var senate: JSONValue?

var whatItDid: String?

var forAmericans: String?

var lawNumber: String?

var billNumber: String?

var cosponsorCount: Double?

var recordedVotes: [JSONValue]?

var congressGovUrl: String?

var markets: [String: JSONValue]?

}

struct CivicMonthDto: Codable, Hashable {

var month: String

var today: String

var days: [CivicDayDto]

var legend: [String: String]

}

struct CivicOnThisDayDto: Codable, Hashable {

var date: String

var exactMatch: Bool

var items: [CivicLawDto]

}

struct CivicProfileDto: Codable, Hashable {

var bioguideId: String

var name: String

var party: String

var state: String

var chamber: String

var district: Double?

var imageUrl: String?

var inOfficeSince: Double?

var phone: String?

var office: String?

var website: String?

var contactFormUrl: String?

var sponsoredThisCongress: Double

var sponsoredBecameLaw: Double

var attendance: [String: JSONValue]

}

struct CivicTallyDto: Codable, Hashable {

var yea: Double

var nay: Double

var label: String?

}

struct CivicTodayDto: Codable, Hashable {

var date: String

var headline: String

var detail: String

var house: CivicChamberTodayDto

var senate: CivicChamberTodayDto

var lastConvened: String?

var lameDuck: Bool

var lameDuckNote: String?

var glossary: [CivicGlossaryDto]

}

struct CreateOrderDto: Codable, Hashable {

var plan: String

}

struct DelegationDto: Codable, Hashable {

var zip: String

var stateCode: String

var stateName: String

var districts: [String]

var isSplitDistrictZip: Bool

var senators: [DelegationMemberDto]

var representatives: [DelegationMemberDto]

}

struct DelegationMemberDto: Codable, Hashable {

var bioguideId: String?

21 / 316

swift_space/Sources/API/Generated/Models.swift

var name: String

var party: String

var state: String

var chamber: String

var district: Double?

var imageUrl: String?

var totalVotes: Double?

var voted: Double?

var missed: Double?

var attendancePct: Double?

var partyUnityPct: Double?

}

struct DeleteResponseDto: Codable, Hashable {

var success: Bool

}

struct DigestResultDto: Codable, Hashable {

var recipientCount: Double

}

struct FeedItemDto: Codable, Hashable {

var billId: String

var displayNumber: String

var billType: String

var title: String

var citizenSummary: String?

var eventType: String

var chamber: String?

var actionDate: String

var actionText: String

var sponsor: JSONValue?

}

struct FeedResponseDto: Codable, Hashable {

var date: String

var items: [FeedItemDto]

var previousDateWithActivity: String?

var nextDateWithActivity: String?

}

struct ForgotPasswordDto: Codable, Hashable {

var email: String

}

struct HistoryArchiveDto: Codable, Hashable {

var title: String

var url: String

}

struct HistoryItemDto: Codable, Hashable {

var id: String

var kind: String

var title: String

var date: String

var year: Double

var congress: Double?

var signedBy: String?

var forAmericans: String?

var lawNumber: String?

var billNumber: String?

var modernBillId: String?

}

struct HistorySearchDto: Codable, Hashable {

var archives: [HistoryArchiveDto]?

var landmarks: [HistoryItemDto]

var laws: [HistoryItemDto]

var totalLaws: Double

var coverage: String

var isPremium: Bool

}

struct ImpactSectorDto: Codable, Hashable {

var sector: String

var direction: String

22 / 316

swift_space/Sources/API/Generated/Models.swift

var rationale: String

}

struct LawItemDto: Codable, Hashable {

var billId: String

var displayNumber: String

var lawNumber: String

var title: String

var signedDate: String

var sponsor: JSONValue?

}

struct LawsResponseDto: Codable, Hashable {

var items: [LawItemDto]

var page: Double

var totalPages: Double

var total: Double

var limited: Bool

var windowDays: Double

var lockedCount: Double

}

struct LoginDto: Codable, Hashable {

var email: String

var password: String

}

struct MeResponseDto: Codable, Hashable {

var user: UserDto

}

struct MemberVoteDto: Codable, Hashable {

var bioguideId: String?

var name: String

var party: String

var state: String

var position: String

var category: String

}

struct NewsletterStatsDto: Codable, Hashable {

var total: Double

var newsletter: Double

var membership: Double

var business: Double

}

struct OrderResponseDto: Codable, Hashable {

var orderId: String

var plan: String

var amountCents: Double

}

struct PushTokenDto: Codable, Hashable {

var token: String

}

struct PushTokenResponseDto: Codable, Hashable {

var success: Bool

}

struct ResetPasswordDto: Codable, Hashable {

var email: String

var code: String

var newPassword: String

}

struct RollCallDto: Codable, Hashable {

var available: Bool

var chamber: String

var congress: Double

var session: Double

var rollNumber: Double

var question: String?

var result: String?

var date: String?

23 / 316

swift_space/Sources/API/Generated/Models.swift

var total: Double

var yea: Double

var nay: Double

var present: Double

var notVoting: Double

var members: [MemberVoteDto]

}

struct SaveBillDto: Codable, Hashable {

var billId: String

}

struct SavedBillDto: Codable, Hashable {

var billId: String

var congress: Double

var billType: String

var billNumber: Double

var displayNumber: String

var title: String

var sponsor: JSONValue?

var latestActionDate: String?

var latestActionText: String?

var lawNumber: String?

var savedAt: String

}

struct SavedListResponseDto: Codable, Hashable {

var items: [SavedBillDto]

var savedCount: Double

var savedLimit: Double?

}

struct SearchResponseDto: Codable, Hashable {

var items: [BillSummaryDto]

var page: Double

var totalPages: Double

var total: Double

}

struct SessionActivityDto: Codable, Hashable {

var congress: Double

var session: Double

var chambers: [ChamberActivityDto]

}

struct SessionActivityJobDto: Codable, Hashable {

var ok: Bool

}

struct SessionReminderDto: Codable, Hashable {

var enabled: Bool

}

struct SignupDto: Codable, Hashable {

var email: String

var password: String

var name: String

}

struct SpendingBillDto: Codable, Hashable {

var billId: String

var displayNumber: String

var title: String

var latestAction: String?

var latestActionDate: String?

var becameLaw: Bool

var congressGovUrl: String

}

struct SponsorDto: Codable, Hashable {

var name: String

var party: String?

var state: String?

var district: Double?

}

24 / 316

swift_space/Sources/API/Generated/Models.swift

struct SubscribeDto: Codable, Hashable {

var email: String

var name: String?

var interest: String?

}

struct SubscribeResponseDto: Codable, Hashable {

var success: Bool

var alreadySubscribed: Bool

}

struct SuccessDto: Codable, Hashable {

var success: Bool

}

struct SuccessResponseDto: Codable, Hashable {

var success: Bool

}

struct SyncResultDto: Codable, Hashable {

var synced: Double

var events: Double

}

struct TaxBreakdownDto: Codable, Hashable {

var available: Bool

var annualTax: Double

var isEstimate: Bool

var fiscalYearLabel: String

var perPersonDeficit: Double?

var categories: [TaxCategoryDto]

var spendingBills: [SpendingBillDto]

var sources: [String]

var fallback: Bool

var note: String

}

struct TaxCategoryDto: Codable, Hashable {

var category: String

var share: Double

var annual: Double

var daily: Double

}

struct UpdatePreferencesDto: Codable, Hashable {

var digestEmail: String?

var digestEnabled: Bool?

var pushAlertsEnabled: Bool?

}

struct UserDto: Codable, Hashable {

var id: String

var email: String

var name: String

}

struct VerifyResponseDto: Codable, Hashable {

var isPremium: Bool

}

struct VerifyTransactionDto: Codable, Hashable {

var signedTransaction: String

}

struct VoteDto: Codable, Hashable {

var chamber: String?

var congress: Double?

var session: Double?

var rollNumber: Double?

var date: String?

var question: String?

var result: String?

var yea: Double?

var nay: Double?

var present: Double?

var notVoting: Double?

25 / 316

swift_space/Sources/API/Generated/Models.swift

var url: String?

}

struct VoteExplorerDto: Codable, Hashable {

var chamber: String

var query: String

var count: Double

var houseContactUrl: String

var senateContactUrl: String

var entries: [VoteExplorerEntryDto]

}

struct VoteExplorerEntryDto: Codable, Hashable {

var id: String

var chamber: String

var congress: Double

var session: Double

var rollNumber: Double

var date: String

var question: String

var result: String

var bill: String?

var contactUrl: String

var emailSubject: String

}

