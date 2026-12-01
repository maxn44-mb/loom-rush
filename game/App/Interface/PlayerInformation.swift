import SwiftUI

/// The same records are published as the two GitHub Pages documents.
struct PlayerInformation: Decodable {
    enum Page {
        case privacy, support
        var title: String { self == .privacy ? "Privacy policy" : "Player support" }
        var filename: String { self == .privacy ? "privacy.html" : "index.html" }
    }

    struct Section: Decodable {
        let heading: String
        let body: String
    }

    let updated: String
    let supportEmail: String
    let siteURL: String
    let privacy: [Section]
    let support: [Section]

    static let bundled: PlayerInformation? = {
        guard let url = Bundle.main.url(forResource: "PlayerInformation", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PlayerInformation.self, from: data)
    }()
}

struct PlayerInformationDesk: View {
    let page: PlayerInformation.Page
    let back: () -> Void

    var body: some View {
        Station(title: page.title, district: "brass", onBack: back) { _ in
            if let info = PlayerInformation.bundled {
                if page == .privacy {
                    Text("Updated \(info.updated)").font(WorksMetal.small)
                }
                if page == .support {
                    Text("For help, feedback or a privacy request, include the room, what happened and your game version. Share only the details needed to understand the problem.")
                }
                if !info.supportEmail.isEmpty, let address = URL(string: "mailto:" + info.supportEmail) {
                    Link(info.supportEmail, destination: address).accessibilityLabel("Email support, \(info.supportEmail)")
                        .frame(minHeight: 44)
                }
                ForEach(page == .privacy ? info.privacy : info.support, id: \.heading) { section in
                    VStack(alignment: .leading, spacing: 6) {
                        WorksTitle(section.heading, size: 17, color: WorksMetal.brass)
                            .accessibilityAddTraits(.isHeader)
                        Text(section.body).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let base = URL(string: info.siteURL), base.scheme == "https", base.host != nil {
                    Link("Read on the web", destination: base.appendingPathComponent(page.filename))
                        .frame(minHeight: 44)
                }
            } else {
                Text("This copy of the game could not open the booklet. Both pages are also available from the Loom Rush App Store listing.")
            }
        }
    }
}
