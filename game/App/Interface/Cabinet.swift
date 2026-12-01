import SwiftUI
import RushCore
import RushSave

enum DeskPage {
    case home, play, pilots, journal, settings, daily, summary
    #if DEBUG
    case testingLab
    #endif
}
struct Readouts: Equatable {
    var health = 4, maxHealth = 4, room = 1, enemies = 0, pollen = 0, kills = 0
    var name = "", biome = "", boss = false
    var bossHealth = 0, bossMax = 0
    var bellEntering = false
    var objective = RoomObjective.hunt, litLamps = 0
    var journey = JourneyWorld.works
}

@MainActor
final class Cabinet: ObservableObject {
    @Published var page: DeskPage = .home
    @Published var paused = false
    @Published var phase = GamePhase.playing
    @Published var profile: CabinetProfile
    @Published var readings = Readouts()
    @Published var notice: String?
    @Published var result: ShiftResult?
    @Published private(set) var farewellComplete = false
    @Published private(set) var awaitingJournal = false
    @Published var unlocked: [Pilot] = []
    private(set) var previousBest = 0
    private(set) var roomsCleared = 0
    private(set) var fellInBattle = false
    @Published private(set) var passage: JourneyWorld?
    @Published var roomBanner = false
    @Published private(set) var sentFirefly = false
    @Published private(set) var opening: CastleOpeningPlayback?
    @Published private(set) var castleChanges: [CastleMilestone] = []
    private var pendingHomeHighlight: CastleMilestone?
    private(set) var viewingID = UUID()
    private var departure = CastleRestoration()
    var inCastle: Bool { page != .play && !(page == .settings && returnPage == .play) }
    var canReplayArrival: Bool { page == .settings && returnPage == .home && labMenu == nil }
    @Published private(set) var visualStyle = VisualStyle.inkAndCel
    var canChangeVisualStyle: Bool { canReplayArrival && opening == nil }
    private var activeShift: GameWorld?
    #if DEBUG
    private var labWorld: GameWorld?
    var world: GameWorld? { labWorld ?? activeShift }
    var isTesting: Bool { labWorld != nil || labMenu != nil }
    @Published var labChapter: JourneyWorld?
    private struct LabMenuVisit {
        var chapter: JourneyWorld
        var finalFirefly: Bool
        let originalProfile: CabinetProfile
    }
    @Published private var labVisit: LabMenuVisit?
    var labMenu: JourneyWorld? { labVisit?.chapter }
    var deliversFireflies: Bool { !isTesting || labVisit?.finalFirefly == true }
    static let labSeed: UInt64 = 54
    #else
    var world: GameWorld? { activeShift }
    private var labMenu: JourneyWorld? { nil }
    var isTesting: Bool { false }
    var deliversFireflies: Bool { true }
    #endif
    var tutorialStep: Int { isTesting ? 4 : profile.tutorialStep }
    var homeChapter: JourneyWorld { labMenu ?? profile.homeWorld }
    var awaitsWorldPassage: Bool { deliversFireflies && profile.hasWorldPassage }
    private let vault: CabinetVault
    private var canSave = true
    private(set) var readOnlyRun = false
    private let unsettledMessage = "The journal couldn’t keep this round yet. Your sparks are waiting. Choose an action to try again."
    private(set) var journalStartsAtRecords = false
    private(set) var journalStartsAtWorldPath = false
    private var returnPage: DeskPage = .home
    private var lastSavedAt: Double = 0
    private var bannerUntil: Double = 0
    private var tutorialStart = 0.0
    private var hasJumped = false, hasFired = false, hasRushed = false
    private var recoveredWorld: GameWorld?
    #if DEBUG
    private var receiptFailureFixture = ["-qa", "-fail-first-bank"].allSatisfy(ProcessInfo.processInfo.arguments.contains)
    #endif
    var selected: Pilot { Pilot(rawValue: profile.selectedPilot) ?? .wick }
    var hasShift: Bool { labMenu == nil && profile.activeID != nil && (activeShift != nil || recoveredWorld != nil) }
    var displayedPilot: Pilot { world?.character ?? recoveredWorld?.character ?? selected }
    var savedRoom: Room? { (activeShift ?? recoveredWorld)?.room }
    var dailyKey: String { DailyShift.key(for: Date()) }
    var nextPilotGoal: (pilot: Pilot, instruction: String)? {
        let active = world ?? recoveredWorld
        if !profile.isUnlocked(Pilot.fern.rawValue) {
            return (.fern, (active?.room.number ?? 0) >= 3 ? "Record this round to unlock Fern." : "Reach room 3 to unlock Fern.")
        }
        if !profile.isUnlocked(Pilot.cinder.rawValue) {
            return (.cinder, (active?.stats.bosses ?? 0) > 0 ? "Record this round to unlock Cinder." : "Silence the Bellkeeper to unlock Cinder.")
        }
        return nil
    }

    init() {
        var path = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("RoomRush")
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-qa") {
            path = path.appendingPathComponent("QualityAssurance")
            if args.contains("-fresh"), FileManager.default.fileExists(atPath:path.path) { try? FileManager.default.removeItem(at:path) }
        }
        #endif
        vault = CabinetVault(directory: path)
        profile = vault.load()
        canSave = vault.state != .newerVersion && vault.state != .unreadable
        readOnlyRun = !canSave
        if let data = profile.checkpoint, profile.activeID != nil {
            recoveredWorld = try? JSONDecoder().decode(GameWorld.self, from: data)
            if recoveredWorld?.isValidSnapshot != true { recoveredWorld = nil }
            if recoveredWorld == nil { notice = "The saved room couldn’t reopen. Your journal is available." }
        }
        if vault.state == .newerVersion { notice = "A newer version saved this journal. This session will play without saving." }
        if vault.state == .unreadable { notice = "The journal couldn’t be read. Its files are preserved. This session will play without saving." }
        if vault.state == .recovered { notice = "Your journal was restored from its backup." }
        var requestedStyle = profile.settings.visualStyle
        #if DEBUG
        if args.contains("-qa") {
            if args.contains("-classic-art") { requestedStyle = .classic }
            else if args.contains("-ink-cel") { requestedStyle = .inkAndCel }
        }
        #endif
        if RoomSprites.activate(requestedStyle) {
            visualStyle = requestedStyle
        } else {
            useClassicAfterArtFailure()
        }
        #if DEBUG
        if args.contains("-qa"), let i = args.firstIndex(of: "-depth-mode"),
           args.indices.contains(i + 1), let mode = LivingDepthIntensity(rawValue: args[i + 1]) {
            profile.settings.livingDepth = mode
        }
        if args.contains("-qa"), args.contains("-reduce-motion") { profile.settings.reducedMotion = true }
        if args.contains("-qa"), args.contains("-settled") {
            profile.completeIntroduction()
            profile.bookmarkLesson(args.contains("-lesson") ? .hearth : .complete)
        }
        if args.contains("-qa"), let i = args.firstIndex(of: "-opening-at"),
           args.indices.contains(i + 1), let time = Double(args[i + 1]) {
            profile.rememberIntroduction(seconds: time)
        }
        if args.contains("-qa"), args.contains("-living-castle"), profile.totalRuns == 0 {
            let id = UUID()
            profile.activeID = id
            profile.discovered = Set(UpgradeID.allCases.prefix(8).map(\.rawValue))
            profile.finish(ShiftResult(id: id, date: Date(), pilot: "wick", room: 14, kills: 64,
                                       pollen: 72, bells: 3, duration: 450, daily: nil))
            profile.completeIntroduction()
            profile.bookmarkLesson(.complete)
            profile.tutorialStep = 4
            persist()
        }
        if args.contains("-qa"), args.contains("-restored"), profile.totalRuns == 0 {
            let id = UUID()
            profile.activeID = id
            profile.bookmarkLesson(.complete)
            profile.discovered.insert(UpgradeID.arcSpool.rawValue)
            profile.finish(ShiftResult(id: id, date: Date(), pilot: "wick", room: 9, kills: 22,
                                       pollen: 13, bells: 1, duration: 180, daily: nil))
            profile.completeIntroduction()
            persist()
        }
        if args.contains("-qa"), args.contains("-fresh"),
           let index = args.firstIndex(of: "-window-lights"), args.indices.contains(index + 1),
           let count = Int(args[index + 1]), (1...FireflyWindow.lightsPerWorld * JourneyWorld.allCases.count).contains(count) {
            let run = UUID()
            let savedID = profile.activeID
            profile.activeID = run
            let origin = args.firstIndex(of: "-glass-origin").flatMap { i in
                args.indices.contains(i + 1) ? JourneyWorld(rawValue: args[i + 1]) : nil
            } ?? .works
            for ordinal in 1...count { profile.sendFirefly(run: run, roomsCleared: ordinal, chapter: origin) }
            profile.activeID = savedID
            profile.settleFireflies(through: count - (args.contains("-three-arrivals") ? 3 : 1))
            profile.completeIntroduction()
            profile.bookmarkLesson(.complete)
            persist()
        }
        if args.contains("-qa"), let index = args.firstIndex(of: "-room"), args.indices.contains(index+1), let room = Int(args[index+1]) {
            let mode: GamePhase = args.contains("-draft") ? .draft : (args.contains("-defeated") ? .defeated : .playing)
            profile.completeIntroduction()
            profile.bookmarkLesson(.complete)
            profile.tutorialStep = 4
            let preview = GameWorld.preview(seed: 54, roomNumber: room, phase: mode,
                                      lastHeart: args.contains("-last-heart"), lastSentry: args.contains("-last-sentry"),
                                      rushTarget: args.contains("-rush-target"),
                                      bellEntrance: args.contains("-bell-entrance") || args.contains("-arrival"),
                                      lastBell: args.contains("-last-bell"), ashBloom: args.contains("-ash-bloom"))
            if args.contains("-watch-visitor") { preview.stageVisitingEnemy() }
            if mode == .draft && args.contains("-lab-draft") {
                labWorld = preview
                labChapter = preview.room.journeyWorld
            } else {
                let run = UUID()
                preview.stayInCurrentWorld()
                activeShift = preview
                profile.activeID = run
                if mode == .draft {
                    profile.sendFirefly(run: run, roomsCleared: preview.stats.roomsCleared, chapter: preview.room.journeyWorld)
                }
            }
            page = .play
            syncWorld()
            checkpoint()
            if mode == .playing, args.contains("-arrival") { showRoomBanner() }
            if mode == .defeated { finish() }
        }
        #endif
        departure = profile.castleRestoration
        if page == .home, let terminal = recoveredWorld, terminal.phase.isFinished {
            activeShift = terminal
            page = .play
            syncWorld()
            finish()
        }
        #if DEBUG
        // A direct fixture starts at the requested station or room.
        if args.contains("-qa") && !Set(["-settled", "-restored", "-living-castle", "-window-lights", "-skip-launch"]).isDisjoint(with: args) { return }
        #endif
        if page == .home {
            beginOpening(from: profile.introductionSeconds, launchCut: true)
        }
    }

    private func beginOpening(from seconds: Double, launchCut: Bool) {
        viewingID = UUID()
        opening = CastleOpeningPlayback(from: seconds, launchCut: launchCut, checkpoint: { [weak self] time in
            self?.bookmarkOpening(time, background: true)
        }, completion: { [weak self] in
            self?.finishOpening()
        })
    }

    private func bookmarkOpening(_ seconds: Double, background: Bool = false) {
        guard !profile.introductionCompleted else { return }
        profile.rememberIntroduction(seconds: seconds)
        persist(background: background)
    }

    func replayOpening() {
        guard canReplayArrival else { return }
        beginOpening(from: 0, launchCut: false)
        page = .home
        RushAudio.shared.scoreOpening(at: 0)
    }

    func finishOpening() {
        guard opening != nil else { return }
        opening = nil
        if !profile.introductionCompleted {
            profile.completeIntroduction()
            persist()
        }
        updateScore()
    }

    func bookmarkLesson(_ step: HallLesson, fitting: UpgradeID? = nil) {
        guard step != profile.hallLesson else { return }
        profile.bookmarkLesson(step, fitting: fitting)
        if step == .complete { profile.tutorialStep = 4 }
        persist()
    }

    func replayLesson() {
        viewingID = UUID()
        bookmarkLesson(.hearth)
        selectPage(.home)
    }

    func appeared() {
        applySound()
        RushAudio.shared.setActive(true)
        updateScore()
    }
    func selectPage(_ next: DeskPage, showWorldPath: Bool = false) {
        #if DEBUG
        if next == .testingLab {
            if let visit = labVisit {
                profile = visit.originalProfile
                labVisit = nil
                viewingID = UUID()
                applySound()
            }
            if page == .home { labChapter = nil }
        }
        #endif
        if next == .settings { returnPage = page }
        if next == .journal {
            journalStartsAtWorldPath = showWorldPath
            journalStartsAtRecords = page == .summary || (page == .play && phase == .defeated)
        }
        RushAudio.shared.play(.menu)
        page = next
    }
    func back() {
        RushAudio.shared.play(.menu)
        page = page == .settings ? returnPage : .home
    }
    /// Purchase, balance and equipped appearance become visible together after the write.
    @discardableResult
    func changeWardrobe(_ item: AtelierItem, purchase: Bool, worn: Bool = true) -> Bool {
        guard canSave || labMenu != nil else {
            notice = "The wardrobe needs a writable journal to keep your purchase."
            return false
        }
        var next = profile
        let changed = purchase ? next.purchase(item) : next.equip(item, worn: worn)
        guard changed else { return false }
        do {
            if labMenu == nil { try vault.save(next) }
            profile = next
            RushAudio.shared.play(purchase ? .dyerBell : .menu)
            return true
        } catch {
            saveFailed()
            return false
        }
    }

    func pick(_ pilot: Pilot) {
        guard profile.isUnlocked(pilot.rawValue) else { return }
        profile.selectedPilot = pilot.rawValue
        persist()
        selectPage(.home)
    }
    private func endlessSeed() -> UInt64 {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-qa"), let i = args.firstIndex(of:"-seed"), args.indices.contains(i+1), let seed = UInt64(args[i+1]) {
            return seed
        }
        #endif
        return UInt64.random(in: UInt64.min...UInt64.max)
    }
    func start(daily: Bool = false, practicedAtHome: Int = 0) {
        #if DEBUG
        if let labMenu {
            let number = daily ? 1 : labMenu.rooms.lowerBound
            let seed = daily ? DailyShift.seed(for: dailyKey) : Self.labSeed
            startLabRoom(number, seed: seed)
            return
        }
        #endif
        // Keep the receipt and its shift ID together until the journal records the reward.
        guard !awaitingJournal else { return }
        readOnlyRun = !canSave
        result = nil
        unlocked = []
        farewellComplete = false
        hasFired = false; hasJumped = false; hasRushed = false
        sentFirefly = false
        departure = profile.castleRestoration
        castleChanges = []
        if hasShift {
            activeShift = activeShift ?? recoveredWorld
            activeShift?.stayInCurrentWorld()
            recoveredWorld = nil
        } else {
            let key = daily ? dailyKey : nil
            let seed = key.map(DailyShift.seed(for:)) ?? endlessSeed()
            let pilot = daily ? Pilot.wick : selected
            activeShift = GameWorld(seed: seed, character: pilot, landing: daily ? .works : profile.homeWorld)
            profile.activeID = UUID()
            profile.activeDaily = key
        }
        guard let world else { return }
        if world.phase == .draft && world.room.isBoss { returnFromClearedRound(); return }
        profile.tutorialStep = max(profile.tutorialStep, min(2, practicedAtHome))
        tutorialStart = world.player.position.x
        paused = false; page = .play; lastSavedAt = world.stats.elapsed
        syncWorld()
        showRoomBanner()
        updateScore(); checkpoint()
    }
    #if DEBUG
    func visitLabMenu(_ chapter: JourneyWorld) {
        guard page == .testingLab, labMenu == nil else { return }
        labVisit = LabMenuVisit(chapter: chapter, finalFirefly: false, originalProfile: profile)
        // The register lends the visit its own wardrobe, lesson and delivered glass.
        // Its round and purchases never enter the player's journal.
        profile.bookmarkLesson(.complete)
        profile.settleFireflies(through: profile.fireflies.total)
        viewingID = UUID()
        selectPage(.home)
    }

    func visitLabRoom(_ number: Int) {
        guard page == .testingLab, (1...JourneyWorld.finalRoom).contains(number) else { return }
        startLabRoom(number, seed: Self.labSeed)
    }

    func practiseLastFirefly(in chapter: JourneyWorld) {
        guard page == .testingLab, labVisit == nil else { return }
        labVisit = LabMenuVisit(chapter: chapter, finalFirefly: true, originalProfile: profile)
        profile = profile.oneFireflyShort(in: chapter)
        presentLabRoom(GameWorld(seed: Self.labSeed, character: selected, lastFireflyIn: chapter))
    }

    private func startLabRoom(_ number: Int, seed: UInt64) {
        presentLabRoom(GameWorld(seed: seed, character: selected, startingAtRoom: number))
    }

    private func presentLabRoom(_ visit: GameWorld) {
        labWorld = visit
        labChapter = visit.room.journeyWorld
        sentFirefly = false
        farewellComplete = false
        paused = false
        page = .play
        syncWorld()
        showRoomBanner()
        updateScore()
    }

    func returnToLab() {
        guard let labWorld else { return }
        labChapter = labWorld.room.journeyWorld
        self.labWorld = nil
        roomBanner = false
        paused = false
        selectPage(.testingLab)
        updateScore()
    }

    #endif
    func togglePause() {
        guard page == .play, phase == .playing else { return }
        paused.toggle()
        if paused { checkpoint() }
        RushAudio.shared.play(.menu)
        updateScore()
    }
    func takeHomeHighlight() -> CastleMilestone? {
        guard labMenu == nil else { return nil }
        defer { pendingHomeHighlight = nil }
        return pendingHomeHighlight
    }

    func dock() {
        castleChanges = profile.castleRestoration.newMilestones(since: departure)
        pendingHomeHighlight = castleChanges.first ?? pendingHomeHighlight
        checkpoint(); paused = false; page = .home
        updateScore()
    }
    func setActive(_ active: Bool) {
        if awaitingJournal { retrySettlement() }
        if active, canSave, !awaitingJournal, vault.state == .waitingForAccess {
            persist()
        }
        if !active, let opening { bookmarkOpening(opening.sceneTime) }
        if !active, page == .play {
            if phase == .playing { paused = true }
            checkpoint()
        }
        if active { updateScore() }
        RushAudio.shared.setActive(active)
    }
    func settingsChanged() {
        applySound(); persist()
    }

    func selectVisualStyle(_ style: VisualStyle) {
        guard canChangeVisualStyle, style != visualStyle || style != profile.settings.visualStyle else { return }
        guard canSave else {
            if style == .classic {
                _ = RoomSprites.activate(.classic)
                visualStyle = .classic
                applySound()
                notice = "Classic is active for this session. The journal couldn’t keep the change."
            } else {
                notice = "The journal must be writable to keep your art style."
            }
            return
        }
        guard RoomSprites.activate(style) else {
            useClassicAfterArtFailure()
            return
        }
        var next = profile
        next.settings.visualStyle = style
        do {
            try vault.save(next)
            profile = next
            visualStyle = style
            applySound()
        } catch {
            if style == .classic {
                visualStyle = .classic
                applySound()
                notice = "Classic is active for this session. The journal couldn’t keep the change."
            } else {
                _ = RoomSprites.activate(visualStyle)
                saveFailed()
            }
        }
    }

    func useClassicAfterArtFailure() {
        _ = RoomSprites.activate(.classic)
        visualStyle = .classic
        notice = [notice, "Ink & Cel artwork couldn’t open. The castle is using Classic."].compactMap { $0 }.joined(separator: " ")
        if page == .play && phase == .playing { paused = true; updateScore() }
        applySound()
    }
    private func applySound() {
        let s = profile.settings
        RushAudio.shared.configure(music:s.music,effects:s.effects,haptics:s.haptics,
                                   chamber: visualStyle == .inkAndCel && s.chamberScore)
    }
    private func updateScore() {
        if let opening {
            RushAudio.shared.scoreOpening(at: opening.elapsed)
        } else if page == .play, phase == .defeated {
            RushAudio.shared.setScore(.farewell)
        } else if paused {
            RushAudio.shared.setScore(.silent)
        } else if inCastle {
            RushAudio.shared.setScore(profile.castleRestoration.contains(.seedling) ? .homeRestored : .home)
        } else {
            guard page == .play, let world else { return }
            let chapter = world.room.journeyWorld
            guard world.room.isBoss, world.phase == .playing else {
                RushAudio.shared.setScore(.route(chapter))
                return
            }
            if chapter != .works {
                RushAudio.shared.setScore(.route(chapter, guardian: true))
            } else if let remaining = world.bellEntranceRemaining {
                RushAudio.shared.setScore(.bellEntrance, at: GameWorld.bellEntranceDuration - remaining)
            } else if let farewell = world.bellFarewell {
                RushAudio.shared.setScore(.bellRelease, at: GameWorld.bellFarewellDuration - farewell.remaining)
            } else {
                RushAudio.shared.setScore(readings.bossHealth > 0 ? .bellkeeper : .workshop)
            }
        }
    }
    private func saveFailed() {
        if vault.state == .newerVersion || vault.state == .unreadable { canSave = false }
        if page == .play && phase == .playing { paused = true; updateScore() }
        if notice == nil { notice = "Progress couldn’t be saved. The previous journal is preserved." }
    }
    private func persist(background: Bool = false) {
        guard canSave, labMenu == nil else { return }
        if background {
            vault.scheduleSave(profile) { [weak self] error in
                if error != nil { self?.saveFailed() }
            }
            return
        }
        do { try vault.save(profile) }
        catch { saveFailed() }
    }
    func checkpoint(background: Bool = false) {
        guard !isTesting, canSave, let world = activeShift, profile.activeID != nil else { return }
        do { profile.checkpoint = try JSONEncoder().encode(world); lastSavedAt = world.stats.elapsed; persist(background: background) }
        catch { notice = "This room couldn’t be saved. Your previous checkpoint is preserved." }
    }
    func choose(_ upgrade: UpgradeID) {
        guard let world, world.phase == .draft, world.choices.contains(upgrade) else { return }
        // A legacy journal may be parked at the fitting bench immediately after its guardian.
        if !isTesting && world.room.isBoss { returnFromClearedRound(); return }
        world.choose(upgrade)
        sentFirefly = false
        if !isTesting { profile.discovered.insert(upgrade.rawValue) }
        syncWorld(); updateScore(); showRoomBanner(); checkpoint()
    }
    func redraw() {
        guard let world, world.redrawParts() else { return }
        RushAudio.shared.play(.menu)
        syncWorld()
        checkpoint()
    }

    func settleFireflies() {
        let window = profile.fireflies
        guard deliversFireflies, passage == nil, window.delivered < window.total else { return }
        if profile.hasWorldPassage {
            passage = profile.homeWorld
            return
        }
        profile.settleFireflies(through: window.total)
        persist()
    }
    private func showRoomBanner() {
        guard let world else { return }
        if world.room.isBoss { roomBanner = false; return }
        roomBanner = true
        bannerUntil = world.stats.elapsed + 2.0
    }

    func crossWorldThreshold(from source: JourneyWorld) -> Bool {
        guard passage == source, profile.homeWorld == source, profile.hasWorldPassage else { return false }
        var arrived = profile
        arrived.settleFireflies(through: arrived.shrineThreshold)
        if canSave && labMenu == nil {
            do { try vault.save(arrived) }
            catch {
                passage = nil
                saveFailed()
                return false
            }
        }
        profile = arrived
        #if DEBUG
        if labVisit?.finalFirefly == true {
            labVisit?.chapter = arrived.homeWorld
            labVisit?.finalFirefly = false
        }
        #endif
        return true
    }

    func finishWorldPassage() {
        passage = nil
        viewingID = UUID()
    }

    private func returnFromClearedRound() {
        #if DEBUG
        if labVisit?.finalFirefly == true {
            labWorld = nil
            profile.activeID = nil
            roomBanner = false
            paused = false
            viewingID = UUID()
            selectPage(.home)
            updateScore()
            return
        }
        #endif
        finish()
        if !awaitingJournal { leaveSummary() }
    }

    func tick(_ events: [GameEvent]) {
        guard let world, page == .play else { return }
        let bossFell = events.contains { $0.kind == .bossDefeat }
        let hasLampCue = events.contains { $0.kind == .lampLit }
        let hasTransitionCue = events.contains { $0.kind == .roomClear || $0.kind == .upgrade || $0.kind == .bossIntro }
        for event in events {
            switch event.kind {
            case .jump: hasJumped = true; RushAudio.shared.play(.jump)
            case .land: RushAudio.shared.play(.land)
            case .fire: hasFired = true; RushAudio.shared.play(.attack)
            case .hurt: if world.phase != .defeated { RushAudio.shared.play(.hurt) }
            case .kill: if !bossFell { RushAudio.shared.play(.defeat) }
            case .coin: if !hasLampCue { RushAudio.shared.play(.coin) }
            case .roomEnter: if !hasTransitionCue { RushAudio.shared.play(.room) }
            case .roomClear:
                if deliversFireflies, let run = profile.activeID {
                    sentFirefly = profile.sendFirefly(run: run, roomsCleared: world.stats.roomsCleared,
                                                      chapter: event.clearedChapter ?? world.room.journeyWorld)
                }
                RushAudio.shared.play(.reward)
            case .upgrade: RushAudio.shared.play(.upgrade)
            case .bossIntro: RushAudio.shared.play(.boss)
            case .bossDefeat: RushAudio.shared.play(.victory)
            case .death: break // The final hit has its own scored scene.
            case .stomp: RushAudio.shared.play(.stomp)
            case .rush: hasRushed = true; RushAudio.shared.play(.rush)
            case .rushReady: if world.phase == .playing { RushAudio.shared.play(.rushReady) }
            case .parry: RushAudio.shared.play(.parry)
            case .bellAim: RushAudio.shared.play(.bellAim)
            case .bellSweep: RushAudio.shared.play(.bellSweep)
            case .bellRing: RushAudio.shared.play(.bellRing)
            case .lampLit: RushAudio.shared.lightRelay(number: world.lamps.filter(\.lit).count)
            default: break
            }
        }
        let oldPhase = phase
        if tutorialStep == 0 && abs(world.player.position.x - tutorialStart) > 12 { profile.tutorialStep = 1 }
        if tutorialStep == 1 && hasJumped { profile.tutorialStep = 2 }
        if tutorialStep == 2 && (hasFired || world.stats.kills > 0) { profile.tutorialStep = 3 }
        if tutorialStep == 3 && hasRushed { profile.tutorialStep = 4 }
        if roomBanner && world.stats.elapsed >= bannerUntil { roomBanner = false }
        let roomChanged = readings.room != world.room.number
        syncWorld()
        if (!isTesting && phase == .chapterComplete) || (sentFirefly && awaitsWorldPassage && events.contains { $0.kind == .roomClear }) {
            returnFromClearedRound()
        } else if phase.isFinished { finish() }
        else if roomChanged { showRoomBanner(); updateScore(); checkpoint() }
        else if oldPhase != phase || events.contains(where: { $0.kind == .bossReady || $0.kind == .bossDefeat || $0.kind == .roomClear }) { updateScore(); checkpoint() }
        else if world.stats.elapsed - lastSavedAt >= 10 { checkpoint(background: true) }
    }
    private func syncWorld() {
        guard let w = world else { return }
        let b = w.enemies.first { $0.kind == .bellkeeper }
        let r = Readouts(
            health: w.player.health, maxHealth: w.player.maxHealth, room: w.room.number, enemies: w.enemies.count,
            pollen: w.availablePollen, kills: w.stats.kills, name: w.room.name, biome: w.room.biome.rawValue,
            boss: w.room.isBoss, bossHealth: b?.health ?? 0, bossMax: b?.maxHealth ?? 0,
            bellEntering: w.bellEntranceRemaining != nil, objective: w.room.objective,
            litLamps: w.lamps.filter(\.lit).count, journey: w.room.journeyWorld
        )
        if readings != r { readings = r }
        if phase != w.phase { phase = w.phase }
    }
    func endRound() {
        guard page == .play, paused, !isTesting else { return }
        finish()
        if !awaitingJournal { leaveSummary() }
    }

    func finish() {
        #if DEBUG
        if let labWorld {
            if labWorld.phase == .defeated { updateScore() } else { returnToLab() }
            return
        }
        #endif
        guard let w = world, let id = profile.activeID else { return }
        previousBest = profile.bestRoom
        roomsCleared = w.stats.roomsCleared
        fellInBattle = w.phase == .defeated
        result = ShiftResult(
            id: id, date: Date(), pilot: w.character.rawValue, room: w.room.number, kills: w.stats.kills,
            pollen: w.stats.coins, bells: w.stats.bosses, duration: w.stats.elapsed,
            daily: profile.activeDaily, bankedPollen: w.availablePollen,
            journeyCompleted: w.phase == .victory || (profile.homeWorld == .dungeons && profile.hasWorldPassage)
        )
        awaitingJournal = !readOnlyRun
        retrySettlement()
        recoveredWorld = nil
        paused = false
        if !fellInBattle { activeShift = nil; page = .summary }
        updateScore()
    }

    @discardableResult
    private func retrySettlement() -> Bool {
        guard let result else { return false }
        guard profile.activeID == result.id else { return !awaitingJournal }
        let locked = Pilot.allCases.filter { !profile.isUnlocked($0.rawValue) }
        if awaitingJournal {
            do {
                #if DEBUG
                if receiptFailureFixture {
                    receiptFailureFixture = false
                    throw CocoaError(.fileWriteOutOfSpace)
                }
                #endif
                profile = try vault.record(result, in: profile)
                canSave = true
            }
            catch {
                notice = unsettledMessage
                return false
            }
        } else { profile.finish(result) }
        awaitingJournal = false
        if notice == unsettledMessage { notice = nil }
        castleChanges = profile.castleRestoration.newMilestones(since: departure)
        pendingHomeHighlight = castleChanges.first ?? pendingHomeHighlight
        unlocked = locked.filter { profile.isUnlocked($0.rawValue) }
        return true
    }

    func gatherSpark() {
        guard phase == .defeated, !farewellComplete else { return }
        #if DEBUG
        if isTesting { returnToLab(); return }
        #endif
        if result == nil { finish() }
        guard result != nil else { return }
        farewellComplete = true
    }

    func leaveSummary(for destination: DeskPage = .home) {
        guard retrySettlement() else { return }
        result = nil
        activeShift = nil
        selectPage(destination)
        updateScore()
    }

    func playAgain(after receipt: ShiftResult) {
        guard result?.id == receipt.id, retrySettlement() else { return }
        start(daily: receipt.daily != nil)
    }
}
