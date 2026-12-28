 import SwiftUI import UIKit /// A target for "Write your congressman": a lawmaker or a chamber delegation plus the /// official contact portal and a pre-built subject line.

struct CongressContact: Identifiable, Hashable {

var id: String { recipient + subject }

let recipient: String

let chamber: String // "house" | "senate"

let subject: String

var contactUrl: String? = nil

var detail: String? = nil

var chamberName: String { chamber == "senate" ? "Senate" : "House" } /// Official chamber portal used when no member-specific contact URL is available.

var portalUrl: URL {

if let c = contactUrl, let u = URL(string: c) { return u }

return URL(string: chamber == "senate"

? "https://www.senate.gov/senators/senators-contact.htm"

: "https://www.house.gov/representatives/find-your-representative")!

}

}

/// Compose a message to a member of Congress: edit the draft, copy it, open a mail draft, /// or jump to the official House/Senate contact portal (members take mail through web forms).

struct WriteCongressmanSheet: View {

let contact: CongressContact

@Environment(\.dismiss) private var dismiss

@Environment(\.openURL) private var openURL

@State private var message = ""

@State private var copied = false

var body: some View {

NavigationStack {

ScrollView {

VStack(alignment: .leading, spacing: Theme.spacing12) {

Text("To \(contact.recipient)")

.font(.headline).foregroundStyle(Theme.navy)

if let d = contact.detail {

Text(d).font(.caption).foregroundStyle(Theme.secondaryText)

}

Text("SUBJECT").font(.caption2.weight(.bold)).foregroundStyle(Theme.secondaryText) Text(contact.subject) .font(.subheadline.weight(.semibold)) .padding(10) .frame(maxWidth: .infinity, alignment: .leading) .background(Theme.background, in: RoundedRectangle(cornerRadius: 8)) Text("MESSAGE").font(.caption2.weight(.bold)).foregroundStyle(Theme.secondaryText) TextEditor(text: $message) .frame(minHeight: 180) .scrollContentBackground(.hidden) .padding(6) .background(Theme.background, in: RoundedRectangle(cornerRadius: 8)) Button { UIPasteboard.general.string = message 58 / 316 swift_space/Sources/Views/Civic/CivicContact.swift copied = true } label: { Label(copied ? "Copied" : "Copy text", systemImage: copied ? "checkmark" : "doc.on.doc")  } .buttonStyle(SecondaryButtonStyle()) Button { var c = URLComponents(string: "mailto:")!

c.queryItems = [

URLQueryItem(name: "subject", value: contact.subject),

URLQueryItem(name: "body", value: message),

]

if let url = c.url { openURL(url) }

} label: { Label("Open in Mail", systemImage: "envelope") }

.buttonStyle(PrimaryButtonStyle())

Button { openURL(contact.portalUrl) } label: {

Label("Open official \(contact.chamberName) contact portal", systemImage: "safari") } .buttonStyle(RedButtonStyle()) Text("Members of Congress accept constituent mail through their official web form. Copy your messag e, then open the portal to paste and send it.") .font(.caption2).foregroundStyle(Theme.secondaryText) } .padding(Theme.spacing16) } .background(Theme.background) .navigationTitle("Write Congress") .navigationBarTitleDisplayMode(.inline) .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } } .onAppear { if message.isEmpty { message = """ Dear \(contact.recipient), As your constituent, I am writing about \(contact.subject.lowercased()).

[Add your thoughts here.]

Sincerely,

[Your name]

[Your address]

"""

}

}

}

}

}

