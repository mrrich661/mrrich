 import Foundation struct Sponsor: Codable, Hashable { var name: String var party: String?

var state: String?

var district: Int?

var formatted: String {

var parts = [name]

if let party = party, let state = state {

if let district = district {

parts.append("(\(party)-\(state)-\(district))")

} else {

parts.append("(\(party)-\(state))")

}

44 / 316

swift_space/Sources/Models/SponsorHelper.swift

}

return parts.joined(separator: " ")

}

}

func parseSponsor(from json: JSONValue?) -> Sponsor? {

guard let json = json else { return nil }

guard case .object(let dict) = json else { return nil }

guard case .string(let name) = dict["name"] else { return nil } var party: String? = nil if case .string(let p) = dict["party"] { party = p } var state: String? = nil if case .string(let s) = dict["state"] { state = s } var district: Int? = nil if case .number(let d) = dict["district"] { district = Int(d) } return Sponsor(name: name, party: party, state: state, district: district) } 