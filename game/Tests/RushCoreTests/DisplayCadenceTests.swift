import XCTest
@testable import RushCore

final class DisplayCadenceTests: XCTestCase {
    #if canImport(Darwin)
    func testActiveDisplayPreferenceAndPowerLimits() {
        func target(_ maximum: Int, _ preference: FrameRatePreference = .automatic,
                    active: Bool = true, lowPower: Bool = false,
                    thermal: ProcessInfo.ThermalState = .nominal) -> Int {
            RefreshPolicy.target(maximum: maximum, preference: preference, active: active, lowPower: lowPower, thermal: thermal)
        }
        XCTAssertEqual(target(120), 120)
        XCTAssertEqual(target(80), 80)
        XCTAssertEqual(target(60, .oneTwenty), 60)
        XCTAssertEqual(target(120, .sixty), 60)
        XCTAssertEqual(target(120, lowPower: true), 60)
        XCTAssertEqual(target(120, thermal: .fair), 80)
        XCTAssertEqual(target(120, .oneTwenty, thermal: .fair), 120)
        XCTAssertEqual(target(120, .oneTwenty, thermal: .serious), 60)
        XCTAssertEqual(target(120, .oneTwenty, thermal: .critical), 30)
        XCTAssertEqual(target(120, active: false), 10)
    }
    #endif

    #if DEBUG
    func testStressCaptureHasTheSameSeededLoadAtDifferentCallbackRates() {
        func run(_ hz: Int) -> GameWorld {
            var fixture = StressEncounter()
            let world = GameWorld.preview(seed: 54, roomNumber: 23)
            for _ in 0..<(hz * 3) {
                fixture.advance(world, seconds: 1 / Double(hz), input: GameInput())
                _ = world.drainEvents()
            }
            return world
        }
        let a = run(120), b = run(80)
        XCTAssertTrue(a.isValidSnapshot)
        XCTAssertGreaterThan(a.enemies.count, 8)
        XCTAssertGreaterThan(a.shots.count, 60)
        XCTAssertGreaterThan(a.coins.count, 30)
        XCTAssertEqual(a.enemies.map(\.position), b.enemies.map(\.position))
        XCTAssertEqual(a.shots.map(\.position), b.shots.map(\.position))
        XCTAssertEqual(a.coins.map(\.position), b.coins.map(\.position))
        XCTAssertEqual(a.stats, b.stats)
    }
    #endif

    func testLoadedBossKeepsIdenticalTimingAcrossChangingRenderRates() {
        // Compare the complete combat trace, not just the final player position.
        // Inputs change on half-second boundaries shared by all these cadences.
        func run(_ rates: [Int]) -> (GameWorld, [EventKind]) {
            let game = GameWorld(seed: 54)
            game.enter(RoomGenerator.make(seed: 54, number: 24))
            // The Nimbus Weaver floats above the floor. Start on its middle
            // buoy so the replay exercises needle fire as well as the new tell.
            let perch = game.room.platforms.min { abs($0.y - 135) < abs($1.y - 135) }!
            game.player.position = Vec2(perch.x + perch.width / 2, perch.y)
            for item in [UpgradeID.glasswing, .forkedWick, .arcSpool, .afterburn, .satellite, .ricochet] {
                game.upgrades[item] = item.maxRank
            }
            game.player.invulnerability = 12
            var trace = [EventKind]()
            for segment in 0..<18 {
                let hz = rates[segment % rates.count]
                for frame in 0..<(hz / 2) {
                    game.advance(seconds: 1 / Double(hz), input: GameInput(
                        move: segment % 4 < 2 ? 1 : -1, jumpHeld: segment.isMultiple(of: 3),
                        rushPressed: frame == 0 && segment % 4 == 1))
                    trace.append(contentsOf: game.drainEvents().map(\.kind))
                }
            }
            return (game, trace)
        }
        let baseline = run([120])
        for rates in [[60], [80], [30], [120, 80, 60, 40]] {
            let (world, trace) = run(rates)
            XCTAssertEqual(trace, baseline.1, "Event sequence at \(rates) Hz")
            XCTAssertEqual(world.player.position, baseline.0.player.position)
            XCTAssertEqual(world.player.velocity, baseline.0.player.velocity)
            XCTAssertEqual(world.player.health, baseline.0.player.health)
            XCTAssertEqual(world.rushReadyFraction, baseline.0.rushReadyFraction)
            XCTAssertEqual(world.roomTime, baseline.0.roomTime)
            XCTAssertEqual(world.stats, baseline.0.stats)
            XCTAssertEqual(world.enemies.map(\.health), baseline.0.enemies.map(\.health))
            XCTAssertEqual(world.enemies.map(\.position), baseline.0.enemies.map(\.position))
            XCTAssertEqual(world.shots.map(\.position), baseline.0.shots.map(\.position))
            XCTAssertEqual(world.orbits, baseline.0.orbits)
        }
        for expected in [EventKind.bossIntro, .jump, .fire, .rush, .land] {
            XCTAssertTrue(baseline.1.contains(expected), "Fixture should exercise \(expected)")
        }
    }
}
