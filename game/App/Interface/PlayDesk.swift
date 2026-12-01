import SwiftUI
import RushCore

struct PlayDesk: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.accessibilityReduceMotion) private var systemReduce

    @ScaledMetric(relativeTo: .headline) private var fullBellTitleWidth: CGFloat = 320

    private var controls: RushControls {
        let settings = desk.profile.settings
        return RushControls(size: settings.controlSize, verticalOffset: settings.controlLift,
                            horizontalOffset: settings.controlInset, opacity: settings.opacity,
                            reducedMotion: settings.reducedMotion || systemReduce, reducedFlashes: settings.reducedFlashes,
                            screenShake: settings.screenShake && !systemReduce,
                            livingDepth: settings.livingDepth, frameRate: settings.frameRate)
    }

    var body: some View {
        if let game = desk.world {
            GeometryReader { geometry in
                let playing = !desk.paused && desk.phase == .playing
                let short = geometry.size.height < 440
                let insetDifference = abs(geometry.safeAreaInsets.leading - geometry.safeAreaInsets.trailing)
                let captionWidth = geometry.size.width - insetDifference - (short ? 24 : 32)
                let compactTitle = short || (desk.readings.boss && captionWidth < fullBellTitleWidth)
                ZStack(alignment: .top) {
                    RushPlayView(game: game, isRunning: playing, controls: controls,
                                 onTick: desk.tick, onPause: desk.togglePause,
                                 farewellComplete: desk.farewellComplete, onGatherSpark: desk.gatherSpark)
                        .ignoresSafeArea()
                        .accessibilityHidden(!playing)
                        .allowsHitTesting(playing)

                    if playing {
                        VStack(spacing: 0) {
                            HUD()
                            if desk.readings.bellEntering || desk.roomBanner {
                                RoomArrival(readings: desk.readings, short: compactTitle, sentFirefly: desk.sentFirefly)
                                    .centeredInPlayWindow(geometry.safeAreaInsets)
                                    .id(desk.readings.room)
                                    .transition(cueTransition)
                            } else if desk.tutorialStep < 4 {
                                TutorialCue(step: desk.tutorialStep, short: short,
                                            reducedMotion: controls.reducedMotion)
                                    .centeredInPlayWindow(geometry.safeAreaInsets)
                            }
                        }
                        .padding(.horizontal, short ? 12 : 16)
                        .padding(.top, short ? 0 : 4)
                        .animation(cueAnimation, value: desk.roomBanner)
                    } else if desk.phase == .defeated {
                        if desk.farewellComplete {
                            SummaryDesk().transition(.opacity)
                        } else {
                            Color.clear
                                .accessibilityElement()
                                .accessibilityLabel("Loom’s last light")
                                .accessibilityIdentifier("farewell.scene")
                                .accessibilityAction(.escape, desk.gatherSpark)
                        }
                    } else if desk.paused {
                        PauseDesk(game: game, size: geometry.size)
                            .transition(cueTransition)
                    } else if desk.phase == .draft {
                        DraftBench(game: game, size: geometry.size)
                            .transition(.identity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(cueAnimation, value: desk.phase)
                .animation(cueAnimation, value: desk.paused)
                .animation(cueAnimation, value: desk.farewellComplete)
            }
        }
    }

    private var cueAnimation: Animation? {
        controls.reducedMotion ? nil : .easeOut(duration: 0.18)
    }
    private var cueTransition: AnyTransition {
        controls.reducedMotion ? .identity : .offset(y: 5).combined(with: .opacity)
    }
}

private enum StageInk {
    static let carbon = WorksMetal.shadow
    static let ivory = WorksMetal.cream
    static let flare = WorksMetal.copper
    static let ochre = WorksMetal.brass
}

private extension RoomObjective {
    var mark: Mark {
        switch self { case .hunt: .moth; case .relay: .lamp; case .warden: .crown; case .boss: .bell }
    }
    var instruction: String {
        switch self {
        case .hunt: "Clear the room"
        case .relay: "Light the lamps"
        case .warden: "Hunt the warden"
        case .boss: "Rush through shots to reflect them"
        }
    }
}

private struct HUD: View {
    @EnvironmentObject private var desk: Cabinet

    var body: some View {
        let r = desk.readings
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 3) {
                    if r.maxHealth <= 6 {
                        ForEach(0..<max(0, r.maxHealth), id: \.self) { i in
                            VitalHeart(filled: i < r.health)
                        }
                    } else {
                        VitalHeart(filled: r.health > 0)
                        Text("\(r.health)/\(r.maxHealth)").font(CelPrint.font(.subheadline, weight: .bold))
                            .foregroundStyle(StageInk.ivory)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(r.health) of \(r.maxHealth) hearts")
                .accessibilityIdentifier("hud.hearts")

                HStack(spacing: 5) {
                    Glyph(r.objective.mark, r.boss || r.objective == .warden ? StageInk.flare : StageInk.ochre, 12)
                        .accessibilityHidden(true)
                    Text(shortObjective(r))
                        .font(CelPrint.font(.footnote, weight: .bold)).monospacedDigit()
                        .foregroundStyle(StageInk.ivory)
                        .accessibilityLabel(objectiveDescription(r))
                        .accessibilityValue("Room \(r.room)")
                        .accessibilityIdentifier("hud.room")
                    if r.boss, r.bossMax > 0 {
                        ZStack(alignment: .leading) {
                            Rectangle().fill(StageInk.ivory.opacity(0.45))
                            Rectangle().fill(StageInk.flare)
                                .frame(width: 39 * min(1, max(0, CGFloat(r.bossHealth) / CGFloat(r.bossMax))))
                        }
                        .frame(width: 39, height: 3)
                        .accessibilityLabel("\(r.journey.bossTitle) health \(r.bossHealth) of \(r.bossMax)")
                    }
                }
                .padding(.horizontal, 4)
                .background { if CelPrint.active { CelRibbon() } else { StageInk.carbon.opacity(0.64) } }
                if CelPrint.active {
                    HStack(spacing: 3) {
                        WorksSprite("prop_coin", count: 4).frame(width: 13, height: 13)
                        Text(String(r.pollen)).font(WorksMetal.number).monospacedDigit()
                    }.foregroundStyle(WorksMetal.cream)
                        .accessibilityElement(children: .ignore).accessibilityLabel(sparkAmount(r.pollen))
                }
            }
            .padding(.leading, 14)
            .padding(.top, 10)
            .shadow(color: .black.opacity(0.85), radius: 1.5, y: 1)
            .allowsHitTesting(false)
            Spacer(minLength: 12)
            Button(action: desk.togglePause) {
                Group {
                    if CelPrint.active {
                        HStack(spacing: 3) {
                            ForEach(0..<2) { _ in Rectangle().fill(WorksMetal.cream).frame(width: 3.5, height: 12) }
                        }.frame(width: 25, height: 23).background { CelTicket(fill: StageInk.carbon) }
                    } else {
                        Canvas { context, size in
                            let x = (size.width - 21) / 2, y = (size.height - 21) / 2
                            let backing = CGRect(x: x, y: y + 2, width: 21, height: 17)
                            context.fill(Path(backing), with: .color(WorksMetal.shadow.opacity(0.88)))
                            for offset: CGFloat in [4, 12] {
                                context.fill(Path(CGRect(x: x + offset, y: y + 5, width: 4, height: 11)), with: .color(WorksMetal.brass))
                                context.fill(Path(CGRect(x: x + offset, y: y + 5, width: 4, height: 2)), with: .color(WorksMetal.cream))
                            }
                        }
                    }
                }
                .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(CabinetPress()).keyboardShortcut("p", modifiers: [])
            .accessibilityLabel("Pause game").accessibilityIdentifier("game.pause")
        }
    }

    private func shortObjective(_ r: Readouts) -> String {
        switch r.objective {
        case .hunt: return r.enemies == 0 ? "Clear" : String(r.enemies)
        case .relay: return "\(r.litLamps)/3"
        case .warden: return "Warden"
        case .boss: return r.journey.bossName
        }
    }

    private func objectiveDescription(_ r: Readouts) -> String {
        switch r.objective {
        case .hunt: return r.enemies == 1 ? "One foe left" : "\(r.enemies) foes left"
        case .relay: return "Light the lamps, \(r.litLamps) of 3 lit"
        case .warden: return "Hunt the warden"
        case .boss: return r.journey.bossTitle
        }
    }
}

private struct VitalHeart: View {
    var filled: Bool
    var body: some View {
        if CelPrint.active && !filled {
            Canvas { context, _ in
                var heart = Path()
                heart.move(to: CGPoint(x: 8, y: 14.5))
                heart.addQuadCurve(to: CGPoint(x: 1.2, y: 5.4), control: CGPoint(x: 0.8, y: 9.2))
                heart.addQuadCurve(to: CGPoint(x: 8.1, y: 5.4), control: CGPoint(x: 2.9, y: -0.7))
                heart.addQuadCurve(to: CGPoint(x: 14.8, y: 6.6), control: CGPoint(x: 14.6, y: -1.3))
                heart.addQuadCurve(to: CGPoint(x: 8, y: 14.5), control: CGPoint(x: 14.4, y: 10.3))
                heart.closeSubpath()
                context.fill(heart, with: .color(WorksMetal.shadow.opacity(0.78)))
                context.stroke(heart, with: .color(WorksMetal.muted), lineWidth: 1.3)
            }.frame(width: 16, height: 16).accessibilityHidden(true)
        } else {
            Glyph(.heart, filled ? WorksMetal.copper : WorksMetal.seam, 16)
                .shadow(color: WorksMetal.shadow, radius: 0, x: 1, y: 1)
        }
    }
}

private struct RoomArrival: View {
    @Environment(\.dynamicTypeSize) private var type
    let readings: Readouts
    let short: Bool
    let sentFirefly: Bool

    var body: some View {
        HStack(spacing: short ? 10 : 15) {
            if CelPrint.active && readings.boss && !type.isAccessibilitySize {
                Group {
                    if readings.journey == .works {
                        WorksSprite("cel_bell_portrait")
                    } else {
                        WorksSprite(JourneyCast.sheet(for: .bellkeeper, in: readings.journey), frame: 4, count: 16)
                    }
                }.frame(width: short ? 40 : 60, height: short ? 42 : 60)
            }
            VStack(spacing: short ? 3 : 5) {
                Text("\(readings.journey.title) · Room \(readings.room)")
                    .font(CelPrint.font(.footnote, weight: .semibold))
                    .foregroundStyle(StageInk.ochre)
                    .accessibilityIdentifier("room.arrival.world")
                WorksTitle(readings.boss ? readings.journey.bossTitle : readings.name,
                           size: short ? 22 : 27)
                    .accessibilityIdentifier("room.arrival.title")
                Text(instruction)
                    .font(CelPrint.font(short ? .footnote : .subheadline))
                    .foregroundStyle(StageInk.ivory)
                if sentFirefly {
                    HStack(spacing: 4) {
                        WorksSprite("firefly_courier", frame: 0, count: 2).frame(width: 20, height: 18)
                        Text("A firefly flew home").font(WorksMetal.small)
                            .foregroundStyle(WorksMetal.brass)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("room.firefly")
                }
            }.fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, short ? 18 : 23)
        .padding(.vertical, short ? 9 : 12)
        .background { CelTicket(fill: StageInk.carbon.opacity(0.97)) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("room.arrival")
        .multilineTextAlignment(.center)
        .shadow(color: .black, radius: 2, y: 1)
        .shadow(color: StageInk.carbon, radius: 5)
        .padding(.top, short ? 0 : 7)
        .allowsHitTesting(false)
    }

    private var instruction: String {
        guard readings.boss else { return readings.objective.instruction }
        switch readings.journey {
        case .works: return readings.objective.instruction
        case .royal: return "Step aside when the Regent lowers its guard."
        case .rooftops: return "Change ledges when the crosswind gathers."
        case .clouds: return "Slip through the gaps between the rings."
        case .dungeons: return "Watch the waterlines. Move to a dry tier."
        }
    }
}

private struct TutorialCue: View {
    let step: Int
    let short: Bool
    let reducedMotion: Bool

    var body: some View {
        let entries: [(Mark, String)] = [(.arrow, "Hold the left side to move"), (.jump, "Hold jump to reach a ledge"),
                                         (.spark, "Get close to fire your needle"), (.rush, "Tap Rush to cut through foes")]
        let entry = entries[min(max(0, step), entries.count - 1)]
        HStack(spacing: 8) {
            Glyph(entry.0, StageInk.ochre, 13).accessibilityHidden(true)
            Text(entry.1).font(CelPrint.font(short ? .subheadline : .body, weight: .semibold))
                .foregroundStyle(StageInk.ivory).accessibilityIdentifier("tutorial.prompt")
        }
        .padding(.horizontal, 10).padding(.vertical, 3)
        .background { if CelPrint.active { CelRibbon() } else { StageInk.carbon.opacity(0.86) } }
        .padding(.top, short ? 1 : 8)
        .contentTransition(reducedMotion ? .identity : .opacity)
        .animation(reducedMotion ? nil : .easeOut(duration: 0.14), value: step)
        .allowsHitTesting(false)
    }
}

private struct PauseDesk: View {
    @EnvironmentObject private var desk: Cabinet
    let game: GameWorld
    let size: CGSize
    @State private var confirmingRestart = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            ViewThatFits(in: .vertical) {
                instrument
                ScrollView { instrument }.scrollIndicators(.hidden)
            }
            .frame(maxWidth: min(size.width - 26, 294))
            .padding(.vertical, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityAddTraits(.isModal)
    }

    private var instrument: some View {
        WorksPlate {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 9) {
                    WorksSprite("fixture_lamp").frame(width: 27, height: 37)
                    VStack(alignment: .leading, spacing: 4) {
                        WorksTitle(confirmingRestart ? "Start again?" : "Paused", size: 24)
                        Text(game.room.journeyWorld.title).font(WorksMetal.small)
                            .foregroundStyle(WorksMetal.brass).accessibilityIdentifier("pause.world")
                        Text(String(format: "%02d  ", game.room.number) + game.room.name)
                            .font(WorksMetal.small).foregroundStyle(WorksMetal.muted)
                    }
                }
                .padding(.bottom, 5)
                Rectangle().fill(WorksMetal.seam).frame(height: 2)
                if desk.isTesting {
                    #if DEBUG
                    WorksAction(title: "Resume", mark: .play, primary: true, action: desk.togglePause)
                        .keyboardShortcut("p", modifiers: []).accessibilityIdentifier("pause.resume")
                    WorksAction(title: "Return to testing lab", mark: .book, action: desk.returnToLab)
                        .accessibilityIdentifier("lab.return")
                    #endif
                } else if confirmingRestart {
                    Text("Record this round and start another from room one.")
                        .font(WorksMetal.body).foregroundStyle(WorksMetal.cream).fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 6)
                    WorksAction(title: "Restart round", mark: .flag, primary: true) {
                        let daily = desk.profile.activeDaily != nil
                        desk.finish()
                        desk.start(daily: daily)
                    }.accessibilityIdentifier("pause.restart.confirm")
                    WorksAction(title: "Go back", mark: .arrow) { confirmingRestart = false }
                } else {
                    WorksAction(title: "Resume", mark: .play, primary: true, action: desk.togglePause)
                        .keyboardShortcut("p", modifiers: []).accessibilityIdentifier("pause.resume")
                    HStack(spacing: 10) {
                        WorksAction(title: "Settings", mark: .gear) { desk.selectPage(.settings) }
                        WorksAction(title: "Restart", mark: .rush) { confirmingRestart = true }
                            .accessibilityIdentifier("pause.restart")
                    }
                    WorksAction(title: "Save & return", mark: .lamp, action: desk.dock)
                        .accessibilityIdentifier("pause.dock")
                    WorksAction(title: "End round", mark: .flag, action: desk.endRound)
                        .accessibilityIdentifier("pause.end")
                    let parts = UpgradeID.allCases.filter { game.upgrades[$0,default: 0] > 0 }
                    if !parts.isEmpty {
                        ScrollView(.horizontal) {
                            HStack(spacing: 6) {
                                ForEach(parts, id: \.self) { part in
                                    HStack(spacing: 1) {
                                        FittingSprite(item: part).frame(width: 25, height: 25)
                                        Text(String(game.upgrades[part,default: 0])).font(WorksMetal.small)
                                    }.accessibilityElement(children: .ignore)
                                        .accessibilityLabel(part.title + ", rank " + String(game.upgrades[part,default: 0]))
                                }
                            }
                        }.scrollIndicators(.hidden).padding(.top, 3)
                    }
                }
            }.foregroundStyle(WorksMetal.cream)
        }
    }
}
