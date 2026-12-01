import SwiftUI
import RushCore

/// The open ledger's flyleaf. Its tinted marginal drawings are the same objects
/// and fittings that appear in the hall and on the workbench.
struct CastleFieldGuide: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.dynamicTypeSize) private var type
    let records: () -> Void
    let discoveries: () -> Void

    private enum Leaf: Int, CaseIterable {
        case footwork, rooms, fittings, home, journey

        var title: String {
            switch self {
            case .footwork: "A keeper's footwork"
            case .rooms: "Through the rooms"
            case .fittings: "The fitting marks"
            case .home: "What comes home"
            case .journey: "Loom’s world path"
            }
        }
    }

    @State private var leaf: Leaf

    init(showWorldPath: Bool = false, records: @escaping () -> Void, discoveries: @escaping () -> Void) {
        self.records = records
        self.discoveries = discoveries
        _leaf = State(initialValue: showWorldPath ? .journey : .footwork)
    }

    private let ink = Color(uiColor: UIColor(rrHex: 0x293a3b))
    private let umber = Color(uiColor: UIColor(rrHex: 0x70503d))

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 610
            VStack(spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 13) {
                        close.fixedSize()
                        Spacer(minLength: 4)
                        recordButton.fixedSize()
                        discoveriesButton.fixedSize()
                    }
                    VStack(spacing: 0) {
                        close.frame(maxWidth: .infinity, alignment: .leading)
                        HStack { recordButton; Spacer(minLength: 4); discoveriesButton }
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 9) {
                        WorksSprite("castle_ledger").frame(width: 38, height: 31)
                        WorksTitle(leaf == .journey ? leaf.title : "Field guide", size: wide ? 26 : 22, color: ink)
                            .accessibilityAddTraits(.isHeader)
                    }.padding(.bottom, 5)
                    bindingLine
                    ScrollView {
                        VStack(alignment: .leading, spacing: 9) {
                            if leaf != .journey {
                                WorksTitle(leaf.title, size: 18, color: umber).accessibilityAddTraits(.isHeader)
                            }
                            leafNotes
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                    }.id(leaf)
                    bindingLine
                    HStack {
                        if let previous = Leaf(rawValue: leaf.rawValue - 1) {
                            paperAction("Previous", backwards: true, id: "guide.previous") { turn(to: previous) }
                        }
                        Spacer()
                        if let next = Leaf(rawValue: leaf.rawValue + 1) {
                            paperAction("Turn leaf", id: "guide.next") { turn(to: next) }
                        } else {
                            paperAction("First leaf", backwards: true, id: "guide.first") { turn(to: .footwork) }
                        }
                    }
                }
                .padding(.horizontal, wide ? 26 : 18).padding(.top, 17).padding(.bottom, 9)
                .foregroundStyle(ink)
                .background { GuidePaper(name: "guide_vellum", margin: 12) }
            }
            .padding(CelPrint.active ? 5 : 0)
            .background { if CelPrint.active { CelBinding() } }
            .frame(width: min(wide ? 565 : 399, max(1, geo.size.width - 20)),
                   height: min(wide ? 552 : 516, max(1, geo.size.height - 8)))
            .centeredInPlayWindow(geo.safeAreaInsets)
            .frame(maxHeight: .infinity)
            .background(Color.black.opacity(0.44).ignoresSafeArea())
        }
        .font(WorksMetal.body)
    }

    private var bindingLine: some View {
        Rectangle().fill(umber.opacity(0.42)).frame(height: 1)
    }

    @ViewBuilder private var leafNotes: some View {
        switch leaf {
        case .footwork:
            note(.arrow, "Walk", "Hold either half of the left rocker. A stick, D-pad, arrow keys or A and D work too.")
            note(.jump, "Jump", "Tap for a hop or hold to reach a ledge. Use Space on a keyboard or A on a controller.")
            note(.rush, "Rush", "Burst through foes and incoming shots with Rush, X or Shift. Watch for blue at Loom’s boots or listen for a chime when Rush is ready.")
            note(.moth, "Fight", "Loom needles nearby foes automatically. Land on a foe from above for a stomp and rebound.")
            Button(action: desk.replayLesson) {
                HStack(spacing: 7) { Glyph(.lamp, umber, 16); Text("Replay the hall lesson") }
                    .frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(CabinetPress()).accessibilityIdentifier("guide.replay")
        case .rooms:
            Button("Trace the five-world route") { turn(to: .journey) }
                .font(WorksMetal.body).buttonStyle(CabinetPress()).frame(minHeight: 44)
            note(.heart, "Hearts", "Enemy contact, shots and active vents cost one heart. After a hit you have a short grace period. Your last heart ends the round.")
            note(.flag, "Objectives", "Clear all foes in a hunt. Touch all three lamps in a relay. In a warden hunt, bring down the marked foe to scatter its escorts.")
            note(.spool, "Bobbin Spider", "Watch the silk under a ledge. When the spider tucks its legs, step aside. It drops straight down and reels itself back up.")
            note(.wing, "Gilt Mender", "Its folded fans open to mend a wounded neighbour. Bring down the mender first.")
            note(.arrow, "Vane Finch", "The finch draws back a wing before firing along its ledge. Its bolt returns from the wall once. Jump tiers or Rush through it.")
            note(.pollen, "Sparks", "Approach dropped sparks to gather them. Cleared rooms sweep up the rest. Each relay lamp gives three more.")
            note(.spool, "Workbench", "Tap one power-up to equip it and enter the next room. The bench opens after the second and fourth rooms of a round. You can redraw once per bench for \(sparkAmount(GameWorld.redrawCost)) when other fittings are available.")
        case .journey:
            worldPath
        case .fittings:
            Text("Ranks last for the round. Single-use fittings grant their effect once. Some pairs work together. Look in Discoveries for fitting pairs.")
                .fixedSize(horizontal: false, vertical: true)
            fitting(.silkSpring, "Common marks ordinary tools and single-use supplies.")
            fitting(.ward, "Rare marks specialised fittings, including this defensive shell.")
            fitting(.arcSpool, "Radiant marks the arc and ember fittings. They turn up more often on a boss workbench.")
            fitting(.thornCrown, "Cursed marks a bargain with a cost.")
        case .home:
            CastleTriptych(ink: ink).frame(maxWidth: .infinity)
            note(.leaf, "The moth window", "Clear a room and a firefly flies home. Twelve fill the leaves around the moth. When the ring fills, a light floats down to a shrine. Light all three shrines to travel to the next world. Touch the glass in the hall to see your ring.")
            note(.lamp, "The sanctuary", "The night crew slept here between rounds. Finish your first round to open the arch. Look in Loom’s nest for the old tender’s note. The Bellkeeper has the missing sanctuary bell.")
            note(.book, "The ledger", "New fitting sketches stay in Discoveries. Your best room and completed rounds stay in Records.")
            note(.pollen, "The wardrobe", "Unspent sparks come home when a round ends. Spend them at the wardrobe. Owned pieces and your chosen look stay with you.")
            note(.play, "Return", "Play Again starts with fresh hearts and your lamplighter’s starting kit. Save & return keeps the current round at the castle door.")
        }
    }

    private var worldPath: some View {
        let saved = desk.savedRoom?.number
        let current = desk.homeChapter
        let completed = desk.profile.fireflies.delivered >= FireflyWindow.lightsPerWorld * JourneyWorld.allCases.count
        return VStack(alignment: .leading, spacing: 10) {
            Text("Twelve fireflies light one shrine. When all three shine, Loom travels to the next world.")
                .font(WorksMetal.small).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(JourneyWorld.allCases, id: \.self) { world in
                    let rooms = world.rooms
                    let passed = completed || rooms.lowerBound < current.rooms.lowerBound
                    let landing = desk.profile.fireflies.landing(in: world)
                    let status: String = if let saved, rooms.contains(saved) {
                        "Saved at room " + String(saved)
                    } else if passed {
                        "Three shrines lit"
                    } else if world == current {
                        "At home · " + String(landing.rings) + " of 3 shrines lit"
                    } else {
                        "Unexplored"
                    }
                    let lit = passed ? 12 : (world == current ? landing.litLeaves : 0)
                    HStack(spacing: 12) {
                        ZStack {
                            Rectangle().fill(umber.opacity(0.36)).frame(width: 1)
                            WorksSprite("chapter_glass_" + world.rawValue, frame: lit, count: 13)
                                .frame(width: 49, height: 53)
                        }.frame(width: 49).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            WorksTitle(world.title, size: 18, color: ink)
                            Text("Rooms \(rooms.lowerBound)–\(rooms.upperBound) · \(world.bossTitle)")
                                .font(WorksMetal.small)
                            Text(status).font(WorksMetal.small).foregroundStyle(umber)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 4)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("guide.path." + world.rawValue)
                }
            }
        }
    }

    private func fitting(_ item: UpgradeID, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            FittingSprite(item: item).frame(width: 33, height: 36)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Glyph(item.rarity == .cursed ? .flame : .spark, FittingSprite.tint(item.rarity), 9)
                        .padding(3).background(ink)
                    Text(item.rarity.rawValue.capitalized + " · " + item.title)
                        .font(WorksMetal.body).foregroundStyle(umber)
                }
                Text(description + " " + item.detail).font(WorksMetal.small)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.accessibilityElement(children: .combine)
    }

    private func note(_ mark: Mark, _ title: String, _ copy: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Glyph(mark, umber, 15).padding(.top, 3)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).foregroundStyle(umber)
                Text(copy).font(WorksMetal.small).fixedSize(horizontal: false, vertical: true)
            }
        }.accessibilityElement(children: .combine)
    }

    private func turn(to next: Leaf) {
        leaf = next
        RushAudio.shared.play(.menu)
    }

    private func paperAction(_ label: String, backwards: Bool = false, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if backwards { Glyph(.arrow, umber, 10).rotationEffect(.degrees(180)) }
                Text(label)
                if !backwards { Glyph(.arrow, umber, 10) }
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).accessibilityIdentifier(id)
    }

    private var close: some View {
        tool("Close", .arrow, backwards: true, id: "page.back", action: desk.back)
    }

    private var recordButton: some View { tool("Records", .flag, action: records) }
    private var discoveriesButton: some View { tool("Discoveries", .book, action: discoveries) }

    private func tool(_ label: String, _ mark: Mark, backwards: Bool = false, id: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if !type.isAccessibilitySize {
                    Glyph(mark, WorksMetal.brass, 12).rotationEffect(.degrees(backwards ? 180 : 0))
                }
                Text(label).font(WorksMetal.body).fixedSize(horizontal: false, vertical: true)
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).foregroundStyle(WorksMetal.cream).accessibilityIdentifier(id ?? label)
    }
}
