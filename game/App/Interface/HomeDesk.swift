import SwiftUI
import RushCore

@MainActor
private final class HomeSession: ObservableObject {
    @Published private(set) var world = HomeMill.make()
    @Published private(set) var nearby: CastleObject?
    @Published var reading: CastleObject?
    private(set) var walked = false, jumped = false
    var entered = false
    private var configuredLesson: HallLesson?
    private var lessonBegan = 0.0, lessonStartX = 0.0
    var lessonWalked: Bool { abs(world.player.position.x - lessonStartX) > 9 }
    var lessonElapsed: Double { world.roomTime - lessonBegan }
    var area: CastleArea { world.castleArea ?? .hall }
    var practiced: Int { walked ? (jumped ? 2 : 1) : 0 }

    func travel(to area: CastleArea) {
        world = HomeMill.make(area: area)
        nearby = nil
        reading = nil
        entered = false
        configuredLesson = nil
        RushAudio.shared.play(.room)
    }

    func prepare(_ lesson: HallLesson, fitting: UpgradeID?) {
        guard area == .hall, lesson != configuredLesson else { return }
        configuredLesson = lesson
        lessonBegan = world.roomTime
        lessonStartX = world.player.position.x
        world.prepareLesson(lesson, fitting: fitting)
    }

    func observe(_ events: [GameEvent]) {
        let x = world.player.position.x
        if abs(x - world.room.start.x) > 10 { walked = true }
        for event in events {
            switch event.kind {
            case .jump: jumped = true; RushAudio.shared.play(.jump)
            case .land: RushAudio.shared.play(.land)
            case .rush: RushAudio.shared.play(.rush)
            case .rushReady: RushAudio.shared.play(.rushReady)
            case .fire: RushAudio.shared.play(.attack)
            case .coin: RushAudio.shared.play(.coin)
            case .hurt: RushAudio.shared.play(.hurt)
            case .kill: RushAudio.shared.play(.reward)
            default: break
            }
        }
        let next = world.nearbyCastleObject
        if next != nearby { nearby = next }
    }
}

struct HomeDesk: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var systemStill
    @ScaledMetric(relativeTo: .body) private var minimumCaptionWidth: CGFloat = 64
    @StateObject private var session = HomeSession()
    @State private var highlighted: CastleMilestone?

    private var live: Bool { phase == .active && desk.page == .home && desk.notice == nil && desk.passage == nil }
    private var playable: Bool { live && desk.opening == nil && session.reading == nil && !desk.awaitsWorldPassage }
    private var restoration: CastleRestoration { desk.profile.castleRestoration }

    var body: some View {
        let s = desk.profile.settings
        let usesCaption = session.area != .hall || desk.profile.hallLesson == .complete
        let controls = RushControls(size: s.controlSize, verticalOffset: s.controlLift, horizontalOffset: s.controlInset,
                                    opacity: s.opacity, reducedMotion: systemStill || s.reducedMotion,
                                    reducedFlashes: s.reducedFlashes, screenShake: s.screenShake && !systemStill,
                                    livingDepth: s.livingDepth, frameRate: s.frameRate)
        let lights = desk.profile.fireflies.landing(in: desk.homeChapter)
        let ceremonyEnds = ShrineHomecoming(lights).duration
        ZStack(alignment: .top) {
            RushPlayView(game: session.world, isRunning: live && session.reading == nil, controls: controls, onTick: { events in
                guard desk.opening == nil, live else { return }
                if session.area == .hall && desk.awaitsWorldPassage {
                    if session.world.roomTime >= ceremonyEnds { desk.settleFireflies() }
                    return
                }
                guard playable else { return }
                session.observe(events)
                if session.area == .hall {
                    if desk.deliversFireflies && desk.profile.fireflies.total > desk.profile.fireflies.delivered,
                       session.world.roomTime >= ceremonyEnds {
                        desk.settleFireflies()
                    }
                    session.prepare(desk.profile.hallLesson, fitting: desk.profile.trialFitting)
                    followLesson(events)
                }
                let canCross = desk.profile.hallLesson == .complete
                    || (desk.profile.hallLesson == .threshold && abs(session.world.player.velocity.x) > 1)
                if canCross && session.world.atHomeEntrance { enter() }
            }, onPause: {
                if desk.opening != nil { desk.finishOpening() }
                else if session.reading != nil { session.reading = nil }
                else if playable { desk.selectPage(.settings) }
            }, castle: CastlePresentation(area: session.area, chapter: desk.homeChapter, restoration: restoration, highlight: highlighted,
                                          furnishing: desk.profile.dress[.nest], fireflies: lights),
                         opening: desk.opening, objects: playable ? objects : [], onInspect: inspectNearby)
                .ignoresSafeArea()
                .accessibilityHidden(!playable)
                .allowsHitTesting(playable)
            if usesCaption {
                GeometryReader { geometry in
                    let safe = CGRect(origin: .zero, size: geometry.size)
                    let thumbs = ThumbLayout(bounds: safe, safe: safe, settings: controls)
                    let betweenThumbs = thumbs.captionWidth >= minimumCaptionWidth
                    let topOfControls = thumbs.faces.values.map(\.minY).min() ?? safe.maxY
                    CastleCaption(area: session.area, nearby: session.nearby, restoration: restoration,
                                  message: hallMessage, inspect: use,
                                  openPath: { desk.selectPage(.journal, showWorldPath: true) })
                        .frame(width: betweenThumbs ? thumbs.captionWidth : thumbs.raisedCaptionWidth)
                        .padding(.bottom, betweenThumbs ? 0 : safe.maxY - topOfControls + 3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                    .opacity(playable ? 1 : 0)
                    .accessibilityHidden(!playable)
                    .allowsHitTesting(playable)
            }

            if desk.page == .home && (!desk.awaitsWorldPassage || desk.opening != nil) && desk.passage == nil {
                if desk.opening != nil {
                    HStack { Spacer(); Button("Skip", action: desk.finishOpening)
                            .accessibilityLabel("Skip introduction").accessibilityIdentifier("castle.skip")
                            #if DEBUG
                            .accessibilityValue(ProcessInfo.processInfo.arguments.contains("-inspect-opening")
                                                ? String(Int(desk.opening?.elapsed ?? 0)) : "")
                            #endif
                            .keyboardShortcut(.escape, modifiers: [])
                            .buttonStyle(HallButtonStyle()) }
                        .padding(.horizontal, 12)
                } else if let object = session.reading {
                    CastleReading(object: object, restoration: restoration, window: desk.profile.fireflies, chapter: desk.homeChapter,
                                  close: { session.reading = nil })
                        .id(object)
                } else if session.area == .hall && desk.profile.hallLesson != .complete {
                    HallLessonRibbon(step: desk.profile.hallLesson, trialFitting: desk.profile.trialFitting, reducedMotion: controls.reducedMotion,
                                     action: actInLesson, fitting: tryFitting, skip: finishLesson,
                                     settings: { desk.selectPage(.settings) })
                        .padding(.horizontal, 12)
                } else {
                    CastleHUD(area: session.area, settings: { desk.selectPage(.settings) })
                }
            }
        }
        .foregroundStyle(WorksMetal.cream)
        .task(id: desk.page == .home) {
            guard desk.page == .home, let change = desk.takeHomeHighlight() else { return }
            highlighted = change
            try? await Task.sleep(for: .seconds(4))
            highlighted = nil
        }
    }

    private var hallMessage: String? {
        if let highlighted { return highlighted.detail }
        if session.area == .sanctuary { return nil }
        #if DEBUG
        if let chapter = desk.labMenu { return "\(chapter.title) · Practice room \(chapter.rooms.lowerBound)" }
        #endif
        if let room = desk.savedRoom { return "At the lit door · Resume room \(room.number)" }
        return desk.profile.totalRuns == 0 ? "Walk to the lit door" : nil
    }

    private var objects: [CastleObjectAction] {
        var actions = session.area.objects.map { object in
            var id = "castle." + object.rawValue
            let height: CGFloat
            switch object {
            case .sanctuaryDoor: height = 68
            case .hallDoor: height = 78
            case .memoryBell: height = restoration.contains(.bellflower) ? 58 : 30
            case .nest: height = 42
            case .ledger:
                height = 29
                id = "menu.journal"
            case .wardrobe:
                height = 59
                id = "menu.pilots"
            case .armillary:
                height = 60
                id = "menu.daily"
            case .roseWindow: height = 38
            }
            let center = Vec2(object.position.x, object.position.y + height / 2)
            return CastleObjectAction(id: id, title: object.title, hint: object.observation(in: restoration),
                                      point: center, width: 36, height: height, isWindow: object == .roseWindow,
                                      use: { use(object) })
        }
        if session.area == .hall {
            var title = desk.hasShift ? "Resume round" : "Begin round"
            #if DEBUG
            if let chapter = desk.labMenu { title = "Practice room \(chapter.rooms.lowerBound)" }
            #endif
            actions.append(.init(id: "menu.begin", title: title,
                                 hint: "Enter the illuminated doorway", point: Vec2(HomeMill.doorX, HomeMill.floor + 37),
                                 width: 40, height: 74, use: enter))
        }
        return actions
    }

    private func followLesson(_ events: [GameEvent]) {
        let step = desk.profile.hallLesson
        switch step {
        case .walk where session.lessonWalked: desk.bookmarkLesson(.jump)
        case .jump where events.contains(where: { $0.kind == .jump }): desk.bookmarkLesson(.rush)
        case .rush where events.contains(where: { $0.kind == .rush }): desk.bookmarkLesson(.target)
        case .target where session.world.stats.kills > 0 && session.lessonElapsed >= 1.4: desk.bookmarkLesson(.pollen)
        case .pollen where session.world.stats.coins > 0 && session.lessonElapsed >= 1.4: desk.bookmarkLesson(.heart)
        default: break
        }
    }

    private func actInLesson() {
        switch desk.profile.hallLesson {
        case .hearth: desk.bookmarkLesson(.walk)
        case .heart:
            session.world.ringPracticeChime()
            desk.bookmarkLesson(.bench)
        case .threshold: enter()
        default: break
        }
    }

    private func tryFitting(_ fitting: UpgradeID) {
        guard desk.profile.hallLesson == .bench else { return }
        RushAudio.shared.play(.upgrade)
        desk.bookmarkLesson(.threshold, fitting: fitting)
    }

    private func finishLesson() {
        desk.bookmarkLesson(.complete)
        session.travel(to: .hall)
    }

    private func inspectNearby() {
        if let station = session.nearby { use(station) }
    }

    private func use(_ object: CastleObject) {
        guard playable else { return }
        switch object {
        case .wardrobe: desk.selectPage(.pilots)
        case .armillary: desk.selectPage(.daily)
        case .ledger: desk.selectPage(.journal)
        default:
            if let area = object.destination(in: restoration) { session.travel(to: area) }
            else { session.reading = object; RushAudio.shared.play(.menu) }
        }
    }

    private func enter() {
        guard playable, session.area == .hall, !session.entered else { return }
        session.entered = true
        desk.bookmarkLesson(.complete)
        desk.start(practicedAtHome: session.practiced)
    }
}

private struct HallButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(WorksMetal.body)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(WorksMetal.shadow.opacity(configuration.isPressed ? 0.92 : 0.67))
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
    }
}
