import SwiftUI
import RushCore

struct CastleSettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                Text("Settings").font(WorksMetal.small)
            } icon: {
                if CelPrint.active { Glyph(.gear, WorksMetal.brass, 18) }
                else {
                    Image(systemName: "gearshape.fill").font(.system(size: 17, weight: .bold))
                        .foregroundStyle(WorksMetal.brass)
                }
            }
            .foregroundStyle(WorksMetal.cream)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background {
                if CelPrint.active { CelRibbon() }
                else { Capsule().fill(WorksMetal.shadow.opacity(0.94)).overlay { Capsule().strokeBorder(WorksMetal.brass.opacity(0.76)) } }
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(CabinetPress()).accessibilityIdentifier("menu.settings")
    }
}

struct CastleHUD: View {
    let area: CastleArea
    let settings: () -> Void
    @EnvironmentObject private var desk: Cabinet

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Spacer(minLength: 0)
            #if DEBUG
            if area == .hall || desk.labMenu != nil {
                Button { desk.selectPage(.testingLab) } label: {
                    Text(desk.labMenu == nil ? "Testing lab" : "Back to lab").font(WorksMetal.small)
                        .foregroundStyle(WorksMetal.cream)
                        .padding(.horizontal, 11).padding(.vertical, 5)
                        .background {
                            if CelPrint.active { CelRibbon() }
                            else { WorksMetal.shadow.opacity(0.9) }
                        }
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(CabinetPress()).accessibilityIdentifier("menu.testingLab")
            }
            #endif
            CastleSettingsButton(action: settings)
        }.padding(.horizontal, 12)
    }
}

struct CastleCaption: View {
    let area: CastleArea
    let nearby: CastleObject?
    let restoration: CastleRestoration
    let message: String?
    let inspect: (CastleObject) -> Void
    let openPath: () -> Void
    @State private var enteringSanctuary = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { prompt; pathButton }.fixedSize(horizontal: true, vertical: false)
            VStack(spacing: 0) { prompt; pathButton }
        }
        .multilineTextAlignment(.center)
        .shadow(color: .black.opacity(0.9), radius: 2, y: 1)
        .task(id: area) {
            enteringSanctuary = area == .sanctuary
            guard enteringSanctuary else { return }
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            enteringSanctuary = false
        }
    }

    @ViewBuilder private var pathButton: some View {
        if area == .hall && nearby == nil {
            Button(action: openPath) {
                Text("World path").font(WorksMetal.body)
                    .foregroundStyle(WorksMetal.brass)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(CabinetPress()).accessibilityIdentifier("menu.worldPath")
        }
    }

    @ViewBuilder private var prompt: some View {
        if let nearby {
            Button { inspect(nearby) } label: {
                Text(nearby.action(in: restoration)).font(WorksMetal.body)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(WorksMetal.cream)
                .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(CabinetPress()).accessibilityIdentifier("castle.nearby")
        } else if let line = enteringSanctuary ? "The old winter roost. A quilt lies folded by the glass." : message {
            Text(line).font(WorksMetal.small).foregroundStyle(WorksMetal.cream)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 3)
                .allowsHitTesting(false)
        }
    }

}

extension CastleObject {
    var mark: Mark {
        switch self {
        case .sanctuaryDoor, .hallDoor: .lamp
        case .wardrobe: .spool
        case .ledger: .book
        case .armillary: .orbit
        case .nest: .moth
        case .memoryBell: .bell
        case .roseWindow: .leaf
        }
    }

    func action(in castle: CastleRestoration) -> String {
        switch self {
        case .sanctuaryDoor: castle.opens(.sanctuary) ? "Enter sanctuary" : "Inspect the arch"
        case .hallDoor: "Return to the hall"
        case .wardrobe: "Open wardrobe"
        case .ledger: "Read field guide"
        case .armillary: "View daily round"
        case .nest: "Look in the nest"
        case .memoryBell: castle.contains(.bellflower) ? "Visit the sanctuary bell" : "Inspect the plinth"
        case .roseWindow: "Read the window"
        }
    }
}
