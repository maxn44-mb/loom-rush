import SwiftUI
import RushCore

/// A single specimen sheet laid over the stopped room. Each specimen is its own fit action.
struct DraftBench: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.dynamicTypeSize) private var type
    @ScaledMetric(relativeTo: .body) private var columnWidth: CGFloat = 178
    let game: GameWorld
    let size: CGSize

    private let ink = Color(uiColor: UIColor(rrHex: 0x302835))
    private let bodyInk = Color(uiColor: UIColor(rrHex: 0x364542))
    private let umber = Color(uiColor: UIColor(rrHex: 0x684936))
    private var rule: Color { umber.opacity(0.42) }
    private var inset: CGFloat { columns ? 22 : 18 }
    private var columns: Bool { !type.isAccessibilitySize && size.width >= 3 * columnWidth + 74 }
    private var sheetWidth: CGFloat { min(max(1, size.width - 26), columns ? 700 : 424) }
    private var nextRoom: Int { game.room.number + 1 }

    var body: some View {
        ZStack {
            // The room stays registered behind the paper, including during a redraw.
            Color.black.opacity(0.38).ignoresSafeArea()
            ViewThatFits(in: .vertical) {
                sheet.fixedSize(horizontal: false, vertical: true)
                ScrollView { sheet }.scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxWidth: sheetWidth)
            .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    title.fixedSize()
                    Spacer(minLength: 0)
                    destination.fixedSize()
                }
                VStack(alignment: .leading, spacing: 3) { title; destination }
            }
            .padding(.bottom, columns ? 11 : 9)
            Divider().overlay(rule)
            if columns {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(game.choices, id: \.self) { item in
                        if item != game.choices.first {
                            Divider().overlay(rule).padding(.vertical, 8)
                        }
                        offer(item)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 3)
            } else {
                VStack(spacing: 0) {
                    ForEach(game.choices, id: \.self) { item in
                        if item != game.choices.first {
                            Divider().overlay(rule.opacity(0.6)).padding(.leading, type.isAccessibilitySize ? 0 : 66)
                        }
                        offer(item)
                    }
                }
            }
            Divider().overlay(rule)
            footer
            #if DEBUG
            if desk.isTesting {
                Button(action: desk.returnToLab) {
                    Text("Return to testing lab").font(WorksMetal.small).foregroundStyle(umber)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(CabinetPress()).accessibilityIdentifier("lab.return")
            }
            #endif
        }
        .padding(.horizontal, inset)
        .padding(.top, columns ? 17 : 15)
        .padding(.bottom, 5)
        .background {
            GuidePaper(name: "guide_vellum", margin: 11)
                .shadow(color: .black.opacity(0.38), radius: 5, y: 3)
                .allowsHitTesting(false)
        }
    }

    private var title: some View {
        WorksTitle("Choose a power-up", size: columns ? 28 : 25, color: ink)
            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("draft.title")
    }

    @ViewBuilder private var destination: some View {
        if game.room.isBoss {
            Text("Next · " + JourneyWorld.at(room: nextRoom).title)
                .font(WorksMetal.small).foregroundStyle(umber)
                .accessibilityIdentifier("bench.nextWorld")
        } else {
            Text("Next · Room \(nextRoom)").font(WorksMetal.small).foregroundStyle(umber)
        }
    }

    private func offer(_ item: UpgradeID) -> some View {
        let preview = game.previewFitting(item)
        let rank = game.upgrades[item, default: 0]
        let specimenSize: CGFloat = columns ? (size.height > 450 ? 75 : 60) : 55
        let specimen = FittingSprite(item: item)
            .frame(width: specimenSize, height: specimenSize)
            .accessibilityHidden(true)
        let name = (Text(item.title).font(CelPrint.font(.title3, weight: .bold))
                    + Text(rank > 0 && !item.consumable ? " · Rank \(rank + 1)" : "").font(WorksMetal.number))
            .foregroundStyle(ink)
        let effect = Text(preview.effect).font(WorksMetal.body).foregroundStyle(bodyInk)
        return Button {
            // A button activates on release of a touch that began on this specimen.
            // The world consumes it only while this draft is still active.
            desk.choose(item)
        } label: {
            Group {
                if type.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) { specimen; name }
                        effect
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else if columns {
                    VStack(spacing: 4) { specimen; name; effect }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    HStack(spacing: 11) {
                        specimen
                        VStack(alignment: .leading, spacing: 3) { name; effect }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Glyph(.arrow, umber, 11).accessibilityHidden(true)
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, columns ? 9 : 3)
            .padding(.vertical, columns ? 9 : 7)
            .frame(maxWidth: .infinity, minHeight: 52)
            .multilineTextAlignment(columns ? .center : .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SpecimenPress(ink: umber))
        .accessibilityLabel(item.title + (rank > 0 && !item.consumable ? ", rank \(rank + 1)" : ""))
        .accessibilityValue(spokenEffect(for: item, preview: preview))
        .accessibilityHint("Take this power-up and enter room \(nextRoom).")
        .accessibilityIdentifier("draft." + item.rawValue)
    }

    private func spokenEffect(for item: UpgradeID, preview: FittingPreview) -> String {
        var text = "\(preview.effect) \(preview.measure), \(preview.before) to \(preview.after). \(item.rarity.rawValue). \(preview.duration)."
        if let partner = item.partner, game.upgrades[partner, default: 0] > 0 { text += " " + item.synergy }
        return text
    }

    private var footer: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { redraw.fixedSize(); Spacer(minLength: 0); wallet.fixedSize() }
            VStack(alignment: .leading, spacing: 0) { redraw; wallet.padding(.bottom, 7) }
        }
    }

    private var redraw: some View {
        Button { desk.redraw() } label: {
            HStack(spacing: 6) {
                Glyph(.spool, umber, 14)
                Text(game.didRedraw ? "Redraw used" : "Redraw · \(sparkAmount(GameWorld.redrawCost))")
                    .font(CelPrint.font(.subheadline, weight: .bold))
            }
            .foregroundStyle(umber)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(CabinetPress()).disabled(!game.canRedraw)
        .opacity(game.canRedraw ? 1 : 0.72)
        .accessibilityIdentifier("bench.redraw")
        .accessibilityHint("Draw new power-ups once per bench.")
    }

    private var wallet: some View {
        HStack(spacing: 4) {
            Glyph(.pollen, umber, 13)
            Text(sparkAmount(game.availablePollen)).font(WorksMetal.small)
        }
        .foregroundStyle(umber)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(sparkAmount(game.availablePollen)) available")
    }
}

private struct SpecimenPress: ButtonStyle {
    let ink: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background {
            if configuration.isPressed {
                CelTag().fill(ink.opacity(0.10))
                    .overlay { CelTag().stroke(ink, lineWidth: 1).padding(1) }
                    .allowsHitTesting(false)
            }
        }
    }
}
