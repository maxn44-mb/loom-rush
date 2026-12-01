import Foundation
import RushCore

public enum VisualStyle: String, CaseIterable, Sendable {
    case inkAndCel, classic
}

public struct CabinetSettings: Codable, Equatable, Sendable {
    public var music = true, effects = true, haptics = true
    public var reducedMotion = false, reducedFlashes = false, screenShake = true
    public var controlSize = 1.0, controlLift = 0.0, controlInset = 0.0, opacity = 0.72
    // Earlier journals omit these keys. An unfamiliar display preference can
    // safely fall back without affecting the journal or its active shift.
    private var depthPreference: String?
    private var refreshPreference: String?
    private var visualPreference: String?
    private var paperFinishDisabled: Bool?
    private var chamberScoreDisabled: Bool?
    public var visualStyle: VisualStyle {
        get {
            guard let visualPreference else { return .inkAndCel }
            return VisualStyle(rawValue: visualPreference) ?? .classic
        }
        set { visualPreference = newValue.rawValue }
    }
    public var paperFinish: Bool {
        get { paperFinishDisabled != true }
        set { paperFinishDisabled = newValue ? nil : true }
    }
    public var chamberScore: Bool {
        get { chamberScoreDisabled != true }
        set { chamberScoreDisabled = newValue ? nil : true }
    }
    public var livingDepth: LivingDepthIntensity {
        get { depthPreference.flatMap(LivingDepthIntensity.init(rawValue:)) ?? .subtle }
        set { depthPreference = newValue == .subtle ? nil : newValue.rawValue }
    }
    public var frameRate: FrameRatePreference {
        get { refreshPreference.flatMap(FrameRatePreference.init(rawValue:)) ?? .automatic }
        set { refreshPreference = newValue == .automatic ? nil : newValue.rawValue }
    }
    public init() {}
}

public struct ShiftResult: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let date: Date
    public let pilot: String
    public let room: Int, kills: Int, pollen: Int, bells: Int
    private let bankedPollen: Int?
    private let completedJourney: Bool?
    public var journeyCompleted: Bool { completedJourney == true }
    public var pollenForHome: Int { max(0, min(pollen, bankedPollen ?? pollen)) }
    public let duration: Double
    public let daily: String?
    public init(id: UUID, date: Date, pilot: String, room: Int, kills: Int, pollen: Int, bells: Int, duration: Double, daily: String?, bankedPollen: Int? = nil, journeyCompleted: Bool = false) {
        completedJourney = journeyCompleted ? true : nil
        self.id = id; self.date = date; self.pilot = pilot; self.bankedPollen = bankedPollen; self.room = room
        self.kills = kills; self.pollen = pollen; self.bells = bells; self.duration = duration; self.daily = daily
    }
}

public struct CabinetProfile: Codable, Equatable, Sendable {
    public var settings = CabinetSettings()
    public var selectedPilot = "wick"
    private struct Wardrobe: Codable, Equatable, Sendable {
        var balance: Int
        var owned: Set<String> = []
        var dress = LoomDress()
    }
    // Before the wardrobe opened, journals kept lifetime pollen with no spending history.
    private var wardrobe: Wardrobe?
    public var pollenBalance: Int { wardrobe?.balance ?? totalPollen }
    public var dress: LoomDress { wardrobe?.dress ?? LoomDress() }
    public func owns(_ item: AtelierItem) -> Bool { wardrobe?.owned.contains(item.rawValue) == true }

    @discardableResult
    public mutating func purchase(_ item: AtelierItem) -> Bool {
        guard !owns(item), pollenBalance >= item.price else { return false }
        var next = wardrobe ?? Wardrobe(balance: pollenBalance)
        next.balance -= item.price
        next.owned.insert(item.rawValue)
        next.dress.wear(item)
        wardrobe = next
        return true
    }

    @discardableResult
    public mutating func equip(_ item: AtelierItem, worn: Bool) -> Bool {
        guard owns(item), var next = wardrobe else { return false }
        if worn {
            guard next.dress[item.slot] != item else { return false }
            next.dress.wear(item)
        } else {
            guard next.dress[item.slot] == item else { return false }
            next.dress.remove(item.slot)
        }
        wardrobe = next
        return true
    }

    public var tutorialStep = 0
    private var lessonBookmark: HallLesson? = .hearth
    public private(set) var trialFitting: UpgradeID?
    public var hallLesson: HallLesson {
        lessonBookmark ?? (totalRuns > 0 || activeID != nil || tutorialStep >= 4 ? .complete : .hearth)
    }

    public mutating func bookmarkLesson(_ step: HallLesson, fitting: UpgradeID? = nil) {
        lessonBookmark = step
        trialFitting = step == .threshold ? fitting : nil
    }
    public private(set) var totalRuns = 0, totalKills = 0, totalPollen = 0, bestRoom = 0, bells = 0
    public private(set) var recent: [ShiftResult] = []
    private var worldPathComplete: Bool?
    public var hasCompletedWorldPath: Bool {
        fireflies.delivered >= FireflyWindow.lightsPerWorld * JourneyWorld.allCases.count ||
            worldPathComplete == true || recent.contains(where: \.journeyCompleted)
    }
    public var discovered: Set<String> = []
    public var dailyBest: [String: Int] = [:]
    public var checkpoint: Data?
    public var activeID: UUID?
    public var activeDaily: String?
    private struct FireflyJournal: Codable, Equatable, Sendable {
        var total = 0, delivered = 0
        var run: UUID?
        var lastClear = 0
        var chapterTotals: [String: Int]?
        var recentOrigins: [JourneyWorld]?
    }
    private var fireflyJournal: FireflyJournal?
    public var homeWorld: JourneyWorld {
        let worlds = JourneyWorld.allCases
        return worlds[min(fireflies.delivered / FireflyWindow.lightsPerWorld, worlds.count - 1)]
    }
    public var shrineThreshold: Int {
        homeWorld.rooms.upperBound / JourneyWorld.roomsPerWorld * FireflyWindow.lightsPerWorld
    }
    public var hasWorldPassage: Bool {
        fireflies.delivered < shrineThreshold && fireflies.total >= shrineThreshold
    }
    public var fireflies: FireflyWindow {
        FireflyWindow(total: fireflyJournal?.total ?? 0, delivered: fireflyJournal?.delivered ?? 0,
                      chapterTotals: fireflyJournal?.chapterTotals ?? [:], recentOrigins: fireflyJournal?.recentOrigins ?? [])
    }
    public func sentFireflyForCurrentClear(_ roomsCleared: Int) -> Bool {
        guard let activeID, let journal = fireflyJournal else { return false }
        return journal.run == activeID && journal.lastClear == roomsCleared
    }

    /// Only real room-clear events call this. An older docked run earns its
    /// first firefly on its next clear, regardless of its previous room count.
    @discardableResult
    public mutating func sendFirefly(run: UUID, roomsCleared: Int, chapter: JourneyWorld = .works) -> Bool {
        guard activeID == run, roomsCleared > 0 else { return false }
        var journal = fireflyJournal ?? FireflyJournal()
        guard journal.run != run || roomsCleared > journal.lastClear else { return false }
        journal.run = run
        journal.lastClear = roomsCleared
        journal.total = accumulating(1, onto: journal.total)
        if chapter != .works {
            var counts = journal.chapterTotals ?? [:]
            counts[chapter.rawValue] = accumulating(1, onto: counts[chapter.rawValue] ?? 0)
            journal.chapterTotals = counts
        }
        if chapter != .works || journal.recentOrigins != nil {
            var recent = journal.recentOrigins ?? []
            recent.append(chapter)
            journal.recentOrigins = Array(recent.suffix(FireflyWindow.leafCount * 2))
        }
        fireflyJournal = journal
        return true
    }

    /// Acknowledging a visit only marks the flight as seen. Its light was
    /// earned, and saved with its checkpoint, in the room where it originated.
    public mutating func settleFireflies(through count: Int) {
        guard var journal = fireflyJournal else { return }
        journal.delivered = min(journal.total, max(journal.delivered, count))
        fireflyJournal = journal
    }

    #if DEBUG
    /// An in-memory visit keeps the keeper's clothes and settings but has its own light ledger and round ID.
    public func oneFireflyShort(in chapter: JourneyWorld) -> Self {
        var counts: [String: Int] = [:]
        for world in JourneyWorld.allCases {
            counts[world.rawValue] = FireflyWindow.lightsPerWorld - (world == chapter ? 1 : 0)
            if world == chapter { break }
        }
        let lit = counts.values.reduce(0, +)
        var visit = self
        visit.activeID = UUID()
        visit.activeDaily = nil
        visit.checkpoint = nil
        visit.fireflyJournal = FireflyJournal(total: lit, delivered: lit, chapterTotals: counts,
                                              recentOrigins: Array(repeating: chapter, count: FireflyWindow.leafCount * 2))
        visit.bookmarkLesson(.complete)
        return visit
    }
    #endif
    // The previous vault generation can finish banking this receipt if the
    // process stops between recording a last hit and sealing the journal.
    var pendingResult: ShiftResult?
    // A fresh player starts at zero. Completed and pre-castle journals both
    // omit this optional key, so an upgrade never interrupts an existing run.
    private var arrivalElapsed: Double? = 0
    public var introductionCompleted: Bool { arrivalElapsed == nil }
    public var introductionSeconds: Double {
        max(0, min(arrivalElapsed ?? 0, CastleArrival.duration))
    }
    public var castleRestoration: CastleRestoration {
        CastleRestoration(totalRuns: totalRuns, bestRoom: bestRoom, fittings: discovered.count, bells: bells)
    }

    public mutating func rememberIntroduction(seconds: Double) {
        guard let arrivalElapsed, seconds.isFinite else { return }
        self.arrivalElapsed = max(arrivalElapsed, min(seconds, CastleArrival.duration))
    }

    public mutating func completeIntroduction() { arrivalElapsed = nil }

    public init() {}

    init(bestRoom: Int, totalRuns: Int, totalKills: Int, totalPollen: Int) {
        self.bestRoom = max(0, bestRoom)
        self.totalRuns = max(0, totalRuns)
        self.totalKills = max(0, totalKills)
        self.totalPollen = max(0, totalPollen)
        arrivalElapsed = nil
        lessonBookmark = nil
    }

    private func accumulating(_ earned: Int, onto total: Int) -> Int {
        let value = max(0, total).addingReportingOverflow(max(0, earned))
        return value.overflow ? Int.max : value.partialValue
    }

    public mutating func finish(_ result: ShiftResult) {
        guard activeID == result.id else { return }
        pendingResult = nil
        totalRuns = accumulating(1, onto: totalRuns)
        totalKills = accumulating(result.kills, onto: totalKills)
        var next = wardrobe ?? Wardrobe(balance: pollenBalance)
        next.balance = accumulating(result.pollenForHome, onto: next.balance)
        wardrobe = next
        totalPollen = accumulating(result.pollen, onto: totalPollen)
        bestRoom = max(bestRoom, result.room)
        bells = accumulating(result.bells, onto: bells)
        if result.journeyCompleted || hasCompletedWorldPath { worldPathComplete = true }
        recent.insert(result, at: 0)
        recent = Array(recent.prefix(16))
        if let daily = result.daily {
            dailyBest[daily] = max(dailyBest[daily] ?? 0, result.room)
            if dailyBest.count > 90, let oldest = dailyBest.keys.min() { dailyBest.removeValue(forKey: oldest) }
        }
        activeID = nil; activeDaily = nil; checkpoint = nil
    }

    public func isUnlocked(_ pilot: String) -> Bool {
        switch pilot {
        case "wick": return true
        case "fern": return bestRoom >= 3
        case "cinder": return bells >= 1
        default: return false
        }
    }
}

public enum DailyShift {
    public static func key(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    public static func seed(for key: String) -> UInt64 {
        key.utf8.reduce(0xcbf29ce484222325) { ($0 ^ UInt64($1)) &* 0x100000001b3 }
    }
}
