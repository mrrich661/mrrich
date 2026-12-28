 import Foundation import Observation @Observable class AccountStore { var account: AccountDto?

var isLoading = false

var isPremium: Bool { account?.isPremium ?? false }

var savedCount: Int { Int(account?.savedCount ?? 0) }

var savedLimit: Int? {

guard let limit = account?.savedLimit else { return nil }

return Int(limit)

}

func load() async {

isLoading = true

defer { isLoading = false }

do {

account = try await APIClient.shared.getAccount()

} catch {

// silent

}

}

func updatePreferences(

digestEmail: String? = nil,

digestEnabled: Bool? = nil,

pushAlertsEnabled: Bool? = nil

) async throws {

let body = UpdatePreferencesDto(

digestEmail: digestEmail,

digestEnabled: digestEnabled,

pushAlertsEnabled: pushAlertsEnabled

)

37 / 316

swift_space/Sources/Models/AccountStore.swift

account = try await APIClient.shared.updatePreferences(body: body) } } 