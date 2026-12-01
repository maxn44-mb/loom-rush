import SwiftUI
import RushCore
import RushSave

/// Look out through the shop's foreground glass onto the actual district plate.
private struct ShopWindow: View {
    let district: String
    var body: some View {
        GeometryReader { box in
            let scale = max(box.size.width/416, box.size.height/300)
            ZStack {
                WorksSprite("atrium-" + district)
                Rectangle().fill(WorksMetal.shadow.opacity(0.49))
                WorksSprite("works_window")
            }
            .frame(width: scale * 416, height: scale * 300)
            .position(x: box.size.width/2,y: box.size.height/2)
        }.clipped().ignoresSafeArea().accessibilityHidden(true)
    }
}

struct Station<Content: View>: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.dynamicTypeSize) private var type
    @ScaledMetric(relativeTo: .body) private var spreadWidth: CGFloat = 625
    let title: String
    let district: String
    var onBack: (() -> Void)? = nil
    @ViewBuilder var content: (Bool) -> Content
    var body: some View {
        GeometryReader { box in
            let wide = box.size.width > spreadWidth && box.size.width > box.size.height * 0.92 && !type.isAccessibilitySize
            let width = min(wide ? 735 : 445, box.size.width - (wide ? 48 : 28))
            let short = box.size.height < 440
            ZStack {
                if desk.inCastle {
                    Color.black.opacity(0.36).ignoresSafeArea()
                } else {
                    ShopWindow(district: district)
                }
                VStack(alignment: .leading, spacing: 1) {
                    HStack {
                        Button { if let onBack { onBack() } else { desk.back() } } label: {
                            HStack(spacing: 6) {
                                Glyph(.arrow, WorksMetal.brass, 13).rotationEffect(.degrees(180))
                                Text("Back").font(WorksMetal.body)
                            }.frame(minWidth: 54,minHeight: 44,alignment: .leading)
                                .contentShape(Rectangle())
                        }.buttonStyle(CabinetPress()).accessibilityIdentifier("page.back")
                        Spacer()
                        if desk.canReplayArrival && onBack == nil {
                            Button { desk.replayOpening() } label: {
                                if CelPrint.active {
                                    HStack(spacing: 4) {
                                        Glyph(.wing, WorksMetal.mint, 14)
                                        Text("Replay arrival")
                                    }.font(WorksMetal.body).frame(minHeight: 44)
                                } else {
                                    Label("Replay arrival", systemImage: "arrow.counterclockwise")
                                        .font(WorksMetal.body).frame(minHeight: 44)
                                }
                            }.buttonStyle(CabinetPress()).accessibilityIdentifier("castle.replay")
                        }
                    }
                    ScrollView {
                        VStack(alignment: .leading, spacing: short ? 10 : 16) {
                            if CelPrint.active {
                                HStack(spacing: 12) {
                                    WorksSprite(title == "Settings" ? "fixture_lamp" : title == "Field journal" ? "castle_ledger" : "guide_wisp")
                                        .frame(width: short ? 25 : 36, height: short ? 24 : 36)
                                    WorksTitle(title, size: short ? 25 : 33).layoutPriority(1).accessibilityAddTraits(.isHeader)
                                    if !type.isAccessibilitySize { CelRule().frame(maxWidth: 110) }
                                }
                            } else {
                                WorksTitle(title, size: short ? 25 : 31)
                                    .shadow(color: WorksMetal.shadow, radius: 0, x: 2, y: 2)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            content(wide).environment(\.celBoundPage, CelPrint.active)
                        }
                        .padding(.horizontal, 3).padding(.top, short ? 2 : 8).padding(.bottom, 20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(minHeight: max(0, panelHeight(box.size.height, wide: wide) - 65), alignment: short ? .top : .center)
                    }.scrollIndicators(.hidden)
                }
                .padding(.horizontal, CelPrint.active ? (wide ? 25 : 17) : (desk.inCastle ? 12 : 0))
                .padding(.vertical, CelPrint.active ? 6 : 0)
                .frame(width: max(1,width), height: panelHeight(box.size.height, wide: wide))
                .background { if CelPrint.active { CelBinding() } else if desk.inCastle { WorksMetal.shadow.opacity(0.96) } }
                .overlay { if desk.inCastle && !CelPrint.active { Rectangle().strokeBorder(WorksMetal.brass.opacity(0.4)).allowsHitTesting(false) } }
                .centeredInPlayWindow(box.safeAreaInsets)
            }
            .frame(width: box.size.width,height: box.size.height)
        }
        .font(WorksMetal.body).foregroundStyle(WorksMetal.cream)
    }

    private func panelHeight(_ height: CGFloat, wide: Bool) -> CGFloat {
        guard desk.inCastle else { return height }
        let limit: CGFloat = CelPrint.active && desk.page == .daily && wide ? 355 : 515
        return min(max(1, height - 14), limit)
    }
}

private struct ShopSpread<L: View,R: View>: View {
    let wide: Bool
    @ViewBuilder var left: L
    @ViewBuilder var right: R
    var body: some View {
        let layout = wide ? AnyLayout(HStackLayout(alignment: .center, spacing: 26)) :
            AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        layout {
            left.fixedSize(horizontal: false,vertical: true).frame(maxWidth: .infinity, alignment: .leading)
            right.fixedSize(horizontal: false,vertical: true).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct MeterLine: View {
    let label: String
    let value: String
    var mark: Mark?
    var body: some View {
        HStack(alignment: .center,spacing: 7) {
            if let mark { Glyph(mark, WorksMetal.brass, 12) }
            Text(label).foregroundStyle(WorksMetal.muted)
            Spacer(minLength: 6)
            Text(value).font(WorksMetal.number).foregroundStyle(WorksMetal.cream)
        }.padding(.vertical, 4)
    }
}

struct PilotPortrait: View {
    var pilot: Pilot
    var body: some View { WorksSprite("pilot_" + pilot.rawValue, count: 8) }
}

/// Stack the selected silks on the same registered body exposure as in the stage.
struct DressedPilotDrawing: View {
    let pilot: Pilot
    let dress: LoomDress
    let exposure: MothExposure
    let classicFrame: Int
    var counterDetail = false

    // The fitting reel was registered from the full-size pose masters.
    private static let counterPoses = [0, 1, 2, 3, 4, 7].map { MothExposure(.breath, $0) }
        + [MothExposure(.acting, 5)] + [0, 6, 10, 11].map { MothExposure(.flight, $0) }

    var body: some View {
        let layers = [pilot.rawValue, dress[.wings]?.rawValue, dress[.scarf]?.rawValue].compactMap { $0 }
        ZStack {
            ForEach(layers, id: \.self) { name in
                if CelPrint.active, counterDetail, let index = Self.counterPoses.firstIndex(of: exposure) {
                    WorksSprite("cel_fitting_" + name, frame: index, count: Self.counterPoses.count)
                } else if CelPrint.active {
                    WorksSprite("cel_motion_" + name + "_" + exposure.reel.rawValue,
                                frame: exposure.index, count: exposure.reel == .breath ? 8 : 12)
                } else {
                    WorksSprite((name == pilot.rawValue ? "pilot_" : "wear_") + name, frame: classicFrame, count: 8)
                }
            }
        }
    }
}

/// Use the keeper's real idle cels, standing on the same ledge as the active game.
private struct KeeperStand: View {
    let pilot: Pilot
    let wide: Bool
    let district: String
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    var body: some View {
        let height: CGFloat = wide ? 164 : 106
        ZStack(alignment: .bottom) {
            WorksSprite("ledge_" + district)
                .frame(width: wide ? 188 : 135, height: wide ? 48 : 33)
            TimelineView(.periodic(from: .now, by: systemReduce || desk.profile.settings.reducedMotion ? 3600 : 0.42)) { date in
                let idle = systemReduce || desk.profile.settings.reducedMotion ? 0 : Int(date.date.timeIntervalSinceReferenceDate/0.42) % 2
                WorksSprite("pilot_" + pilot.rawValue,frame: idle,count: 8)
                    .frame(width: height * 0.83, height: height * 0.84)
            }.padding(.bottom, wide ? 27 : 18)
        }.frame(maxWidth: .infinity).frame(height: height)
            .accessibilityHidden(true)
    }
}

struct PilotsDesk: View {
    @EnvironmentObject private var desk: Cabinet
    @State private var keepers = false
    @State private var inspected: Pilot?
    private var pilot: Pilot { inspected ?? desk.selected }
    private var biome: String { pilot == .fern ? "grove" : pilot == .cinder ? "kiln" : "brass" }
    var body: some View {
        if keepers {
            Station(title: "Lamplighters", district: biome) { wide in
                Button { keepers = false; RushAudio.shared.play(.menu) } label: {
                    Label { Text("Dye shelf") } icon: { Glyph(.spool, WorksMetal.brass, 14) }
                        .font(WorksMetal.body).frame(minHeight: 44)
                }.buttonStyle(CabinetPress())
                pilots(wide)
            }
        } else {
            DyeShelf { keepers = true; RushAudio.shared.play(.menu) }
        }
    }

    private func pilots(_ wide: Bool) -> some View {
        ShopSpread(wide: wide) {
            VStack(alignment: .leading,spacing: 4) {
                KeeperStand(pilot: pilot,wide: wide,district: biome)
                WorksTitle(pilot.title,size: 27,color: WorksMetal.brass)
                Text(pilot.detail).font(WorksMetal.body)
                    .shadow(color: .black, radius: 1, y: 1)
                    .fixedSize(horizontal: false,vertical: true)
            }
        } right: {
            WorksPlate {
                VStack(alignment: .leading,spacing: 0) {
                    ForEach(Pilot.allCases,id: \.self) { candidate in row(candidate) }
                    if desk.profile.isUnlocked(pilot.rawValue) {
                        Rectangle().fill(WorksMetal.seam).frame(height: 1)
                        WorksAction(title: "Choose " + pilot.title, mark: .play, primary: true) { desk.pick(pilot) }
                    }
                }
            }
        }
    }

    private func row(_ item: Pilot) -> some View {
        let available = desk.profile.isUnlocked(item.rawValue)
        return Button {
            if item != pilot { RushAudio.shared.play(.menu); inspected = item }
        } label: {
            HStack(spacing: 8) {
                PilotPortrait(pilot: item).frame(width: 29,height: 33)
                Text(item.title).font(CelPrint.font(.title3, weight: .bold))
                Spacer(minLength: 2)
                if !available {
                    Text(item == .fern ? "Reach room 3" : "Defeat the Bellkeeper")
                        .font(WorksMetal.small).multilineTextAlignment(.trailing).foregroundStyle(WorksMetal.muted)
                } else if item == desk.selected {
                    Glyph(.lamp,WorksMetal.brass,14).accessibilityHidden(true)
                }
            }.foregroundStyle(item == pilot ? WorksMetal.brass : WorksMetal.cream)
                .frame(minHeight: 48).contentShape(Rectangle())
        }.buttonStyle(CabinetPress())
            .accessibilityAddTraits(item == pilot ? .isSelected : [])
            .accessibilityValue(item == desk.selected ? "Current lamplighter" : "")
    }
}

private struct DyeShelf: View {
    let showKeepers: () -> Void
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.dynamicTypeSize) private var type
    @State private var swatch = AtelierItem.tarnSilk
    @State private var receipt: Date?
    @State private var tryingOn = true

    var body: some View {
        GeometryReader { box in
            let side = box.size.width > 620 && box.size.width > box.size.height * 1.22
                && !type.isAccessibilitySize
            if side {
                HStack(spacing: 0) {
                    fittingRoom
                    catalogue(onSide: true, spread: false, labelWares: box.size.height >= 500)
                        .frame(width: min(430, box.size.width * 0.42))
                }
            } else {
                VStack(spacing: 0) {
                    fittingRoom
                        .frame(height: box.size.height * (type.isAccessibilitySize ? 0.32 : 0.52))
                    catalogue(onSide: false, spread: box.size.width > 700 && !type.isAccessibilitySize,
                              labelWares: box.size.width > 700 && !type.isAccessibilitySize)
                }
            }
        }
        .foregroundStyle(WorksMetal.cream).font(WorksMetal.body)
    }

    private var fittingRoom: some View {
        Color.clear
            .background {
                mirror.ignoresSafeArea()
            }
            .overlay(alignment: .top) {
                HStack(alignment: .top, spacing: 8) {
                    back
                    Spacer(minLength: 6)
                    keepers
                }
                .padding(.horizontal, 14)
                .shadow(color: .black, radius: 2, y: 1)
                .background {
                    LinearGradient(colors: [Ink.night.opacity(0.88), Ink.night.opacity(0.62), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .padding(.bottom, -16).ignoresSafeArea()
                }
            }
    }

    private let paperInk = Color(uiColor: UIColor(rrHex: 0x413331))

    private func catalogue(onSide: Bool, spread: Bool, labelWares: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        shelfTitle.fixedSize()
                        Spacer(minLength: 4)
                        purse.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) { shelfTitle; purse }
                }
                if spread {
                    HStack(alignment: .top, spacing: 20) {
                        swatches(labelled: labelWares)
                        details.frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    swatches(labelled: labelWares)
                    details
                }
            }
            .frame(maxWidth: 840, alignment: .leading)
            .padding(.horizontal, spread ? 32 : 18)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background {
            WorksMetal.iron.overlay {
                if CelPrint.active { CelBinding() }
            }.ignoresSafeArea()
        }
        .overlay(alignment: onSide ? .leading : .top) {
            Rectangle().fill(WorksMetal.brass.opacity(0.76))
                .frame(width: onSide ? 1.5 : nil, height: onSide ? nil : 1.5)
                .accessibilityHidden(true)
        }
    }

    private var back: some View {
        Button(action: desk.back) {
            HStack(spacing: 5) {
                Glyph(.arrow, WorksMetal.brass, 13).rotationEffect(.degrees(180))
                Text("Back")
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).accessibilityIdentifier("page.back")
    }

    private var keepers: some View {
        Button(action: showKeepers) {
            HStack(spacing: 5) {
                Glyph(.moth, WorksMetal.brass, 13)
                Text("Lamplighters").fixedSize(horizontal: false, vertical: true)
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress())
    }

    private var shelfTitle: some View {
        WorksTitle("The dye room", size: 28).accessibilityAddTraits(.isHeader)
    }

    private var mirror: some View {
        DyerMirror(pilot: desk.selected, dress: previewDress, swatch: swatch, receipt: receipt)
            .accessibilityLabel("Preview of " + swatch.title)
            .task(id: receipt) {
                guard receipt != nil else { return }
                do { try await Task.sleep(for: .seconds(1.25)) } catch { return }
                receipt = nil
            }
    }

    private var purse: some View {
        HStack(spacing: 6) {
            Glyph(.pollen, WorksMetal.brass, 14)
            Text("\(sparkAmount(desk.profile.pollenBalance)) in your purse").font(WorksMetal.small)
                .accessibilityIdentifier("wardrobe.balance")
        }
    }

    private func swatches(labelled: Bool) -> some View {
        let columns = labelled ? Array(repeating: GridItem(.flexible(), spacing: 5), count: 2)
            : [GridItem(.adaptive(minimum: 44, maximum: 68), spacing: 4)]
        return LazyVGrid(columns: columns, alignment: .leading, spacing: labelled ? 9 : 4) {
            ForEach(AtelierItem.allCases, id: \.self) { item in bobbin(item, labelled: labelled) }
        }
    }

    private var details: some View {
        let ink = paperInk
        let wearing = desk.profile.dress[swatch.slot] == swatch
        let slot: String = switch swatch.slot {
        case .scarf: "Scarf"
        case .wings: "Wing silk"
        case .trail: "Rush trail"
        case .nest: "Nest furnishing"
        }
        let state = wearing ? (swatch.slot == .nest ? "Placed" : "Equipped") : "Owned"
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                WorksSprite("atelier_" + swatch.rawValue).frame(width: 54, height: 54)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(desk.profile.owns(swatch) ? slot + " · " + state : slot).font(WorksMetal.small)
                    WorksTitle(swatch.title, size: 25, color: ink)
                }
            }
            Text(swatch.detail).font(WorksMetal.body).fixedSize(horizontal: false, vertical: true)
            if desk.profile.owns(swatch) {
                let title = swatch.slot == .nest ? (wearing ? "Pack away" : "Place by nest") : (wearing ? "Take off" : "Put on")
                shopAction(title, mark: wearing ? .spool : .play) {
                    if desk.changeWardrobe(swatch, purchase: false, worn: !wearing) {
                        tryingOn = !wearing
                        receipt = nil
                    }
                }.accessibilityIdentifier("wardrobe.equip")
            } else {
                let enough = desk.profile.pollenBalance >= swatch.price
                let verb = swatch.slot == .nest ? "Buy & place" : "Buy & wear"
                shopAction("\(verb) · \(sparkAmount(swatch.price))", mark: .pollen) {
                    if desk.changeWardrobe(swatch, purchase: true) { receipt = Date() }
                }
                .disabled(!enough).opacity(enough ? 1 : 0.64).accessibilityIdentifier("wardrobe.buy")
                if !enough {
                    Text("Collect \(sparkAmount(swatch.price - desk.profile.pollenBalance)) more to buy this.")
                        .font(WorksMetal.small).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 18).padding(.vertical, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { GuidePaper(name: "guide_vellum", margin: 12) }
    }

    private func shopAction(_ title: String, mark: Mark, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Glyph(mark, WorksMetal.brass, 15)
                Text(title).font(WorksMetal.body).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(WorksMetal.cream)
            .padding(.horizontal, 13).padding(.vertical, 4)
            .frame(minHeight: 44)
            .background { CelTicket(fill: WorksMetal.iron, rule: WorksMetal.brass) }
        }.buttonStyle(CabinetPress())
    }

    private var previewDress: LoomDress {
        var result = desk.profile.dress
        if tryingOn { result.wear(swatch) }
        return result
    }

    private func bobbin(_ item: AtelierItem, labelled: Bool) -> some View {
        Button {
            swatch = item
            tryingOn = true
            receipt = nil
            RushAudio.shared.play(.menu)
        } label: {
            VStack(spacing: 2) {
                WorksSprite("atelier_" + item.rawValue)
                    .frame(width: labelled ? 51 : 41, height: labelled ? 51 : 41)
                if labelled {
                    Text(item.title)
                        .font(WorksMetal.small).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
                .padding(.horizontal, labelled ? 4 : 0)
                .padding(.vertical, labelled ? 3 : 0)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background {
                    if item == swatch { CelTicket(fill: WorksMetal.shadow, rule: WorksMetal.brass) }
                }
                .contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).accessibilityLabel(item.title)
            .accessibilityValue(desk.profile.owns(item) ? "Owned" : sparkAmount(item.price))
            .accessibilityAddTraits(item == swatch ? .isSelected : [])
            .accessibilityIdentifier("wardrobe." + item.rawValue)
    }
}

/// One charge carries the keeper from one end of the cutting counter to the other.
/// The direction changes at the next push-off, after both soles have settled.
private struct DyerRush {
    static let take = 0.22
    static let brake = 0.12
    let phase: Double
    let facing: CGFloat

    init(time: Double) {
        let leg = Tuning.rushDuration + Tuning.rushRecovery
        phase = time.truncatingRemainder(dividingBy: leg)
        facing = Int(time / leg).isMultiple(of: 2) ? 1 : -1
    }

    func offset(at time: Double, span: CGFloat) -> CGFloat {
        let rush = max(0, min(1, (time - Self.take) / Tuning.rushDuration))
        let brake = max(0, min(1, (time - Self.take - Tuning.rushDuration) / Self.brake))
        let advance = 0.91 * rush + 0.09 * (1 - (1 - brake) * (1 - brake))
        return (advance - 0.5) * span * facing
    }

    var exposure: MothExposure {
        if phase < Self.take - 0.09 { return MothExposure(.acting, 5) }
        if phase < Self.take { return MothExposure(.flight, 0) }
        if phase < Self.take + Tuning.rushDuration { return MothExposure(.flight, 10) }
        if phase < Self.take + Tuning.rushDuration + Self.brake { return MothExposure(.flight, 11) }
        if phase < Self.take + Tuning.rushDuration + Self.brake + 0.09 { return MothExposure(.flight, 6) }
        return MothExposure(.breath, phase < 0.94 ? 0 : 1)
    }

    var classicFrame: Int {
        switch (exposure.reel, exposure.index) {
        case (.flight, 10): return 5
        case (.flight, 11): return 6
        case (.flight, _): return 7
        default: return 0
        }
    }
}

private struct DyerMirror: View {
    let pilot: Pilot
    let dress: LoomDress
    let swatch: AtelierItem
    let receipt: Date?
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.accessibilityReduceMotion) private var systemStill
    @Environment(\.displayScale) private var displayScale
    @State private var started = Date()

    var body: some View {
        GeometryReader { box in
            let plateWidth = max(box.size.width, box.size.height * 2)
            let size = CGSize(width: plateWidth, height: plateWidth / 2)
            let still = systemStill || desk.profile.settings.reducedMotion
            let gentle = still || desk.profile.settings.reducedFlashes
            let demonstratesRush = swatch.slot == .trail
            let moving = demonstratesRush || (receipt != nil && !gentle)
            let interval: Double? = moving ? (desk.profile.settings.frameRate == .sixty ? 1 / 60.0 : nil) : 1 / 1.7
            // Sample the full-size fitting portrait below its native 296-pixel height.
            let height = min(size.height * 0.34, (CelPrint.active ? 260 : 108) / displayScale)
            let span = max(0, min(height * 2.25, box.size.width * 0.76 - height))
            let floor = size.height * 0.79
            let center = size.width * 0.50
            ZStack {
                WorksSprite("castle_dyer")
                if let furnishing = dress[.nest] {
                    let prop = min(size.height * 0.15, box.size.width * 0.14)
                    WorksSprite("atelier_" + furnishing.rawValue)
                        .frame(width: prop, height: prop)
                        .position(x: center + min(box.size.width * 0.36, span * 0.72 + prop / 2),
                                  y: floor - prop * 0.48)
                }
                TimelineView(.animation(minimumInterval: interval, paused: still)) { tick in
                    let t = still ? 0 : max(0, tick.date.timeIntervalSince(started))
                    let rush = DyerRush(time: still ? DyerRush.take + 0.12 : t)
                    let x = center + (demonstratesRush ? rush.offset(at: rush.phase, span: span) : 0)
                    let breath = [0, 1, 2, 3, 4, 7][Int(t * 1.7) % 6]
                    ZStack {
                        if demonstratesRush, let thread = dress[.trail] {
                            // Each loop is left at its contact point, as in the playable Rush.
                            ForEach(0..<5) { index in
                                let born = DyerRush.take + Double(index) / 30
                                let age = rush.phase - born
                                if age >= 0 && age < 0.19 {
                                    WorksSprite("atelier_" + thread.rawValue)
                                        .frame(width: height * 0.29, height: height * 0.22)
                                        .scaleEffect(x: rush.facing, y: 1)
                                        .opacity(0.76 * (1 - age / 0.19))
                                        .position(x: center + rush.offset(at: born, span: span) - rush.facing * height * 0.19,
                                                  y: floor - height * (0.41 + 0.04 * sin(Double(index))))
                                }
                            }
                        }
                        DressedPilotDrawing(pilot: pilot, dress: dress,
                                           exposure: demonstratesRush ? rush.exposure : MothExposure(.breath, breath),
                                           classicFrame: demonstratesRush ? rush.classicFrame : Int(t * 1.7) % 2,
                                           counterDetail: true)
                            .frame(width: height * 144 / 148, height: height)
                            .scaleEffect(x: demonstratesRush ? rush.facing : 1, y: 1)
                            .position(x: x, y: floor - height * (143.0 / 148 - 0.5))
                        if let receipt, !gentle {
                            let elapsed = tick.date.timeIntervalSince(receipt)
                            if elapsed >= 0 && elapsed < 1.25 {
                                ForEach(0..<6) { i in
                                    let angle = Double(i) * 1.047
                                    Glyph(.spark, WorksMetal.brass, 6)
                                        .opacity(1 - elapsed / 1.25)
                                        .position(x: x + cos(angle) * height * (0.22 + elapsed * 0.28),
                                                  y: floor - height * 0.60 + sin(angle) * height * (0.22 + elapsed * 0.28))
                                }
                            }
                        }
                    }
                }
            }
            .frame(width: size.width, height: size.height)
            .position(x: box.size.width / 2, y: box.size.height / 2)
        }
        .clipped()
        .onChange(of: swatch) { _, _ in started = Date() }
    }
}

struct DailyDesk: View {
    @EnvironmentObject private var desk: Cabinet
    var body: some View {
        Station(title: "Daily round",district: "grove") { wide in
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                let utc = Date.FormatStyle(timeZone: TimeZone(secondsFromGMT: 0)!)
                let key = DailyShift.key(for: timeline.date)
                ShopSpread(wide: wide) {
                    HStack(alignment: .center,spacing: 10) {
                        WorksSprite("relay_lit").frame(width: wide ? 84 : 62,height: wide ? 102 : 77)
                        VStack(alignment: .leading,spacing: 4) {
                            Text(timeline.date.formatted(utc.month(.wide).year())).font(WorksMetal.body)
                            WorksTitle(timeline.date.formatted(utc.day()), size: wide ? 57 : 42,color: WorksMetal.brass)
                        }
                    }.shadow(color: WorksMetal.shadow,radius: 1,y: 1)
                } right: {
                    WorksPlate {
                        VStack(alignment: .leading,spacing: 8) {
                            WorksTitle("Today’s route",size: 20,color: WorksMetal.mint)
                            Text("The same rooms for every keeper. Take Loom as far as you can before midnight UTC.")
                            MeterLine(label: "Best room",value: desk.profile.dailyBest[key].map(String.init) ?? "—",mark: .flag)
                            if desk.hasShift {
                                Text("Finish your saved round to begin the daily round.").font(WorksMetal.small).foregroundStyle(WorksMetal.brass)
                                WorksAction(title: "Resume saved round", mark: .lamp,primary: true) { desk.start() }
                            } else {
                                WorksAction(title: "Start daily round",mark: .play,primary: true) { desk.start(daily: true) }
                                    .accessibilityIdentifier("daily.start")
                            }
                        }
                    }
                }
            }
        }
    }
}

struct JournalDesk: View {
    @EnvironmentObject private var desk: Cabinet
    private enum Spread { case guide, records, discoveries }
    @State private var spread: Spread

    init(showRecords: Bool = false) {
        _spread = State(initialValue: showRecords ? .records : .guide)
    }

    var body: some View {
        if spread == .guide {
            CastleFieldGuide(showWorldPath: desk.journalStartsAtWorldPath, records: { spread = .records },
                             discoveries: { spread = .discoveries })
        } else {
            Station(title: "Field journal",district: "brass") { wide in
                HStack(spacing: 12) {
                    journalTab("Guide", current: false) { spread = .guide }
                    journalTab("Records", current: spread == .records) { spread = .records }
                    journalTab("Discoveries", current: spread == .discoveries) { spread = .discoveries }
                }
                if spread == .discoveries { catalogue(wide: wide) } else { records(wide: wide) }
            }
        }
    }
    private func journalTab(_ title: String,current: Bool,change: @escaping () -> Void) -> some View {
        Button {
            if !current { RushAudio.shared.play(.menu); change() }
        } label: {
            HStack(spacing: 5) {
                Glyph(current ? .play : .book,current ? WorksMetal.brass : WorksMetal.muted,12)
                Text(title).font(WorksMetal.body)
            }.foregroundStyle(current ? WorksMetal.brass : WorksMetal.muted)
                .frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).accessibilityAddTraits(current ? .isSelected : [])
    }

    private func catalogue(wide: Bool) -> some View {
        let found = UpgradeID.allCases.filter { desk.profile.discovered.contains($0.rawValue) }
        return VStack(alignment: .leading,spacing: 9) {
            WorksTitle("\(found.count)/\(UpgradeID.allCases.count) fittings",size: 21,color: WorksMetal.brass)
                .accessibilityLabel("\(found.count) of \(UpgradeID.allCases.count) fittings CATALOGUED")
            WorksPlate {
                if found.isEmpty {
                    HStack(spacing: 13) {
                        FittingSprite(item: .arcSpool).frame(width: wide ? 73 : 51,height: wide ? 73 : 51)
                        Text("Relight the three lamps in room 2. The first fitting you choose will appear here.")
                            .fixedSize(horizontal: false,vertical: true)
                    }.frame(maxWidth: .infinity,alignment: .leading)
                } else {
                    VStack(alignment: .leading,spacing: 12) {
                        ForEach(found,id: \.self) { part in
                            HStack(alignment: .top,spacing: 12) {
                                FittingSprite(item: part).frame(width: 47,height: 47)
                                VStack(alignment: .leading,spacing: 3) {
                                    Text(part.title).font(CelPrint.font(.title3, weight: .bold))
                                        .foregroundStyle(FittingSprite.tint(part.rarity))
                                    Text(part.detail)
                                    Text(part.synergy).font(WorksMetal.small).foregroundStyle(WorksMetal.muted)
                                }
                            }
                        }
                    }.frame(maxWidth: .infinity,alignment: .leading)
                }
            }
        }
    }

    private func records(wide: Bool) -> some View {
        ShopSpread(wide: wide) {
            WorksPlate {
                VStack(alignment: .leading,spacing: 5) {
                    Text("Deepest room").font(WorksMetal.body)
                    WorksTitle(String(format: "%02d",desk.profile.bestRoom),size: 40,color: WorksMetal.brass)
                    MeterLine(label: "Completed rounds", value: String(desk.profile.totalRuns))
                    MeterLine(label: "Enemies defeated", value: String(desk.profile.totalKills))
                    MeterLine(label: "Sparks collected", value: String(desk.profile.totalPollen))
                    MeterLine(label: "Bells silenced", value: String(desk.profile.bells))
                }
            }
        } right: {
            VStack(alignment: .leading,spacing: 8) {
                WorksTitle("Recent rounds",size: 19)
                if desk.profile.recent.isEmpty {
                    RecordIllustration()
                        .frame(height: wide ? 66 : 45).accessibilityHidden(true)
                    Text("Record a round to keep it here.").font(WorksMetal.small)
                } else {
                    ForEach(desk.profile.recent,id: \.id) { result in
                        let pilot = Pilot(rawValue: result.pilot) ?? .wick
                        HStack(spacing: 7) {
                            PilotPortrait(pilot: pilot).frame(width: 25,height: 28)
                            VStack(alignment: .leading,spacing: 1) {
                                Text(result.daily == nil ? pilot.title : "Daily · Loom")
                                if result.journeyCompleted { Text("All five worlds cleared").font(WorksMetal.small).foregroundStyle(WorksMetal.brass) }
                                Text(result.date,style: .date).font(WorksMetal.small).foregroundStyle(WorksMetal.muted)
                            }
                            Spacer()
                            Text(String(format: "%02d",result.room)).font(WorksMetal.number)
                        }
                    }
                }
            }.shadow(color: WorksMetal.shadow,radius: 1,y: 1)
        }
    }
}

struct SettingsDesk: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var informationPage: PlayerInformation.Page?

    var body: some View {
        if let informationPage {
            PlayerInformationDesk(page: informationPage) { self.informationPage = nil }
        } else {
            settings
        }
    }

    private var settings: some View {
        Station(title: "Settings",district: "brass") { wide in
            ShopSpread(wide: wide) {
                WorksPlate {
                    VStack(alignment: .leading, spacing: 0) {
                        WorksTitle("Sound & feel",size: 17,color: WorksMetal.brass).padding(.bottom,5)
                        switchRow("Music", \.music)
                        switchRow("Sound effects", \.effects)
                        switchRow("Haptics", \.haptics)
                        WorksTitle("Display",size: 17,color: WorksMetal.brass).padding(.top,11).padding(.bottom,5)
                        switchRow("Reduce motion", \.reducedMotion)
                        switchRow("Reduce flashes", \.reducedFlashes)
                        switchRow("Screen shake", \.screenShake)
                    }
                }
            } right: {
                WorksPlate {
                    VStack(alignment: .leading,spacing: 5) {
                        WorksTitle("Touch controls",size: 17,color: WorksMetal.brass)
                        ControlLayoutPreview().frame(height: 112)
                        slider("Button size", \.controlSize,0.8...1.4,0.05,"×")
                        slider("Raise buttons", \.controlLift,0...60,2," pt")
                        slider("Move inward", \.controlInset,0...50,2," pt")
                        slider("Button opacity", \.opacity,0.3...1,0.05,"%")
                    }
                }
            }
            WorksPlate {
                VStack(alignment: .leading, spacing: 6) {
                    WorksTitle("Background movement", size: 17, color: WorksMetal.brass)
                    Text(systemReduce || desk.profile.settings.reducedMotion
                         ? "Reduce Motion keeps the scenery still."
                         : "Choose how far the scenery shifts as Loom moves.")
                        .font(WorksMetal.small).foregroundStyle(WorksMetal.muted)
                    displayChoices(LivingDepthIntensity.allCases, \.livingDepth, id: "depth") { $0.rawValue.capitalized }
                    WorksTitle("Frame rate", size: 17, color: WorksMetal.brass).padding(.top, 4)
                    displayChoices(FrameRatePreference.allCases, \.frameRate, id: "frameRate") { $0.title }
                }
            }
            ArtStyleSettings()
            Text("Move with A/D, arrows, a stick or D-pad. Jump with Space or A. Rush with X or Shift. Examine with E or Y. Pause with P or Menu.")
                .font(WorksMetal.small).foregroundStyle(WorksMetal.cream)
                .fixedSize(horizontal: false,vertical: true)
            WorksPlate {
                VStack(alignment: .leading, spacing: 0) {
                    WorksAction(title: "Privacy policy", mark: .book) { informationPage = .privacy }
                        .accessibilityIdentifier("settings.privacy")
                    WorksAction(title: "Player support", mark: .lamp) { informationPage = .support }
                        .accessibilityIdentifier("settings.support")
                }
            }
        }
    }

    private func displayChoices<T: Hashable & RawRepresentable>(_ choices: [T], _ key: WritableKeyPath<CabinetSettings, T>,
                                                                 id: String, title: @escaping (T) -> String) -> some View where T.RawValue == String {
        let setting = binding(key)
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 4)], alignment: .leading, spacing: 4) {
            ForEach(choices, id: \.self) { choice in
                let selected = setting.wrappedValue == choice
                Button { setting.wrappedValue = choice } label: {
                    Text(title(choice)).font(WorksMetal.body)
                        .foregroundStyle(selected ? WorksMetal.shadow : WorksMetal.cream)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if CelPrint.active { CelTicket(fill: selected ? WorksMetal.brass : WorksMetal.iron, rule: selected ? WorksMetal.shadow : WorksMetal.mint) }
                            else { selected ? WorksMetal.brass : WorksMetal.iron }
                        }
                        .contentShape(Rectangle())
                }.buttonStyle(CabinetPress())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("settings." + id + "." + choice.rawValue)
            }
        }
    }

    private func binding<T>(_ key: WritableKeyPath<CabinetSettings,T>) -> Binding<T> {
        Binding(get: { desk.profile.settings[keyPath: key] },set: { value in
            desk.profile.settings[keyPath: key] = value
            desk.settingsChanged()
        })
    }

    private func switchRow(_ title: String,_ key: WritableKeyPath<CabinetSettings,Bool>) -> some View {
        let setting = binding(key)
        return Button { setting.wrappedValue.toggle() } label: {
            HStack {
                Text(title)
                Spacer(minLength: 5)
                Text(setting.wrappedValue ? "On" : "Off").font(WorksMetal.small)
                    .foregroundStyle(setting.wrappedValue ? WorksMetal.mint : WorksMetal.muted)
                if CelPrint.active {
                    Glyph(setting.wrappedValue ? .leaf : .pollen, setting.wrappedValue ? WorksMetal.mint : WorksMetal.muted, 19)
                        .frame(width: 24, height: 19)
                } else {
                    Canvas { ctx,_ in
                        ctx.fill(Path(CGRect(x:0,y:5,width:23,height:12)),with:.color(WorksMetal.shadow))
                        ctx.fill(Path(CGRect(x:2,y:5,width:19,height:2)),with:.color(WorksMetal.seam))
                        let x = setting.wrappedValue ? 13 : 3
                        ctx.fill(Path(CGRect(x:x,y:3,width:7,height:10)),with:.color(setting.wrappedValue ? WorksMetal.mint : WorksMetal.muted))
                        ctx.fill(Path(CGRect(x:x+1,y:3,width:5,height:2)),with:.color(WorksMetal.cream))
                    }.frame(width: 24,height: 19)
                }
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress())
            .accessibilityRepresentation { Toggle(title,isOn: setting).toggleStyle(.switch) }
    }

    private func slider(_ title: String,_ key: WritableKeyPath<CabinetSettings,Double>,
                        _ range: ClosedRange<Double>,_ step: Double,_ unit: String) -> some View {
        let setting = binding(key)
        let value = setting.wrappedValue
        let amount = unit == "%" ? String(format:"%.0f%%",value*100) :
            String(format: unit == "×" ? "%.2f%@" : "%.0f%@",value,unit)
        return VStack(alignment: .leading,spacing: 0) {
            HStack {
                Text(title); Spacer(); Text(amount).font(WorksMetal.number).foregroundStyle(WorksMetal.brass)
            }
            GeometryReader { g in
                let w = max(1,g.size.width-12)
                let fraction = max(0,min(1,(value-range.lowerBound)/(range.upperBound-range.lowerBound)))
                ZStack(alignment: .leading) {
                    Rectangle().fill(WorksMetal.shadow).frame(height: 5)
                    Rectangle().fill(WorksMetal.seam).frame(width: w*fraction + 6,height: 3)
                    Rectangle().fill(WorksMetal.brass).frame(width: 11,height: 12)
                        .overlay(alignment: .top) { Rectangle().fill(WorksMetal.cream).frame(height:2) }
                        .offset(x: w*fraction)
                }.frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                        let t = min(1,max(0,(drag.location.x-6)/w))
                        let newValue = range.lowerBound + (t*(range.upperBound-range.lowerBound)/step).rounded()*step
                        let clipped = max(range.lowerBound,min(range.upperBound,newValue))
                        if abs(setting.wrappedValue - clipped) > 0.0001 { setting.wrappedValue = clipped }
                    })
            }.frame(height: 30)
        }.accessibilityRepresentation {
            Slider(value: setting,in: range,step: step) { Text(title) }
                .accessibilityValue(amount)
        }
    }
}

struct SummaryDesk: View {
    @Environment(\.dynamicTypeSize) private var type
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var lit = false

    var body: some View {
        if let result = desk.result {
            GeometryReader { box in
                ViewThatFits(in: .vertical) {
                    banner(result)
                    ScrollView { banner(result) }
                }
                .frame(width: min(364, max(1, box.size.width - 24)))
                .centeredInPlayWindow(box.safeAreaInsets)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .onAppear {
                withAnimation(systemReduce || desk.profile.settings.reducedMotion ? nil : .easeOut(duration: 0.65)) {
                    lit = true
                }
            }
            .onDisappear { lit = false }
        }
    }

    private func banner(_ result: ShiftResult) -> some View {
        let stats = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
        let actions = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 8))
        return VStack(spacing: 6) {
            WorksSprite("farewell_blazon").frame(height: 38)
            WorksTitle(result.journeyCompleted ? "The last lamp is lit" : (desk.fellInBattle ? "A spark remains" : "Round recorded"), size: 25)
                .accessibilityIdentifier("summary.title")
            if result.journeyCompleted {
                Text("From the works to the clouds and home through the deep. All five guardians have fallen silent.")
                    .font(WorksMetal.body).fixedSize(horizontal: false, vertical: true)
            }
            WorksTitle(String(format: "Room %02d", result.room), size: 14, color: WorksMetal.brass)
            stats {
                stat(.flag, "\(desk.roomsCleared) cleared")
                stat(.moth, "\(result.kills) defeated")
                stat(.clock, String(format: "%d:%02d", Int(result.duration) / 60, Int(result.duration) % 60))
            }
            HStack(spacing: 5) {
                Glyph(.pollen, WorksMetal.brass, 12)
                Text(sparkLine(result)).font(WorksMetal.body)
            }
            if result.room > desk.previousBest && result.room > 1 {
                recognition("New personal best", mark: .crown)
            }
            ForEach(desk.unlocked, id: \.self) { pilot in
                recognition(pilot.title + " unlocked", mark: pilot.mark)
            }
            if let change = desk.castleChanges.first {
                Text(change.detail).foregroundStyle(WorksMetal.mint).font(WorksMetal.small)
                    .fixedSize(horizontal: false, vertical: true)
            }
            actions {
                choice("Play Again", mark: .play, primary: true) { desk.playAgain(after: result) }
                    .accessibilityIdentifier("summary.again")
                choice("Return Home", mark: .lamp, primary: false) { desk.leaveSummary() }
                    .accessibilityIdentifier("summary.home")
            }
            Button("Field journal") { desk.leaveSummary(for: .journal) }
                .font(WorksMetal.small).foregroundStyle(WorksMetal.muted)
                .frame(minHeight: 36).buttonStyle(CabinetPress())
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 17)
        .frame(maxWidth: .infinity)
        .background {
            if let cloth = WorksArt.cell("farewell_cloth") {
                Image(uiImage: cloth).interpolation(CelPrint.sampling)
                    .resizable(capInsets: EdgeInsets(top: 14, leading: 16, bottom: 16, trailing: 16), resizingMode: .stretch)
            }
        }
    }

    private func stat(_ mark: Mark, _ value: String) -> some View {
        HStack(spacing: 4) {
            Glyph(mark, WorksMetal.brass, 11)
            Text(value).font(WorksMetal.small)
        }
    }

    private func sparkLine(_ result: ShiftResult) -> String {
        if desk.readOnlyRun { return "\(sparkAmount(result.pollenForHome)) · unsaved round" }
        if desk.awaitingJournal { return "\(sparkAmount(result.pollenForHome)) awaiting the journal" }
        return "\(sparkAmount(result.pollenForHome)) carried home"
    }

    private func recognition(_ name: String, mark: Mark) -> some View {
        HStack(spacing: 7) {
            Glyph(mark, WorksMetal.brass, 13)
                .scaleEffect(lit ? 1 : 0.70)
            WorksTitle(name, size: 14, color: WorksMetal.brass)
        }
        .opacity(lit ? 1 : 0.78)
    }

    private func choice(_ label: String, mark: Mark, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Glyph(mark, primary ? WorksMetal.brass : WorksMetal.mint, 12)
                WorksTitle(label, size: 15)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                let paper = Color(uiColor: UIColor(rrHex: primary ? 0x4c3934 : 0x203e40))
                if CelPrint.active { CelTicket(fill: paper, rule: primary ? WorksMetal.brass : WorksMetal.mint) }
                else { paper.overlay(alignment: .bottom) { Rectangle().fill(primary ? WorksMetal.brass : WorksMetal.mint).frame(height: 1) } }
            }
        }.buttonStyle(CabinetPress())
    }
}
