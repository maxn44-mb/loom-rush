/// Each pane of the Entrance Hall's painted rose holds one room's firefly.
public struct FireflyWindow: Equatable, Sendable {
    public static let leafCount = 12
    public static let lightsPerWorld = 3 * leafCount
    public let total: Int
    public let delivered: Int
    public var rings: Int { total / Self.leafCount }
    public var litLeaves: Int { total % Self.leafCount }

    private let chapterTotals: [String: Int]
    private let recentOrigins: [JourneyWorld]
    public var latestWorld: JourneyWorld { origin(of: total) }

    public init(total: Int = 0, delivered: Int = 0,
                chapterTotals: [String: Int] = [:], recentOrigins: [JourneyWorld] = []) {
        self.total = max(0, total)
        self.delivered = min(self.total, max(0, delivered))
        self.chapterTotals = chapterTotals.filter { $0.value > 0 }
        self.recentOrigins = recentOrigins
    }

    /// Historic journals recorded a single Works window. Its lights and shrine
    /// progress stay in that window when the chapter ledger first opens.
    public func lights(in chapter: JourneyWorld) -> Int {
        if chapter == .works {
            return JourneyWorld.allCases.filter { $0 != .works }.reduce(total) {
                max(0, $0 - (chapterTotals[$1.rawValue] ?? 0))
            }
        }
        return chapterTotals[chapter.rawValue] ?? 0
    }

    /// Ordinal one is the first window light. Two circuits cover both the
    /// preceding panes and the full procession after a long absence.
    public func origin(of ordinal: Int) -> JourneyWorld {
        guard ordinal > 0, ordinal <= total, total - ordinal < recentOrigins.count else { return .works }
        return recentOrigins[recentOrigins.count - 1 - (total - ordinal)]
    }

    /// The archive keeps lifetime totals. A new landing has its own empty rose and three wells.
    public func landing(in chapter: JourneyWorld) -> FireflyWindow {
        let offset = (chapter.rooms.lowerBound - 1) / JourneyWorld.roomsPerWorld * Self.lightsPerWorld
        let count = min(Self.lightsPerWorld, max(0, total - offset))
        let origins = (0..<count).map { origin(of: offset + $0 + 1) }
        return FireflyWindow(total: count, delivered: max(0, delivered - offset),
                             recentOrigins: origins)
    }

}


/// Timing of the cut-glass leaves and the lights carried down to the three shrine niches.
/// On long absences the last circuit plays in full, with up to three recent shrine dedications.
public struct ShrineHomecoming: Equatable, Sendable {
    public struct Transfer: Equatable, Sendable {
        public let ring: Int
        public let start: Double
        public var end: Double { start + 2.25 }
        public var shrine: Int { (ring - 1) % 3 }
    }

    public let firstVisible: Int
    public let arrivals: Int
    public let transfers: [Transfer]
    public let duration: Double
    public let ringsAtStart: Int

    public init(_ window: FireflyWindow) {
        let first = max(window.delivered, window.total - FireflyWindow.leafCount)
        firstVisible = first
        arrivals = window.total - first
        let prior = max(window.delivered / FireflyWindow.leafCount, window.rings - 3)
        ringsAtStart = prior
        var flights = [Transfer]()
        if prior < window.rings {
            for ring in (prior + 1)...window.rings {
                let leaf = ring * FireflyWindow.leafCount - first - 1
                let litAt = leaf < 0 ? 0 : Self.landing(leaf, after: first)
                let start = max(litAt + 0.54, flights.last.map { $0.end + 0.42 } ?? 0)
                flights.append(Transfer(ring: ring, start: start))
            }
        }
        transfers = flights
        let lastLeaf = arrivals > 0 ? Self.landing(arrivals - 1, after: first) + 0.88 : 0
        duration = max(lastLeaf, flights.last.map { $0.end + 0.75 } ?? 0)
    }

    public func landingTime(_ index: Int) -> Double { Self.landing(index, after: firstVisible) }

    private static func landing(_ index: Int, after first: Int) -> Double {
        let crossed = (first % FireflyWindow.leafCount + index) / FireflyWindow.leafCount
        return 1.66 + Double(index) * 0.32 + Double(crossed) * 0.72
    }
}
