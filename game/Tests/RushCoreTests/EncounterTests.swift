import Foundation
import XCTest
@testable import RushCore

final class EncounterTests: XCTestCase {
    func testBellWarningsPrecedeEachAttackInBothPhases() {
        for frenzied in [false, true] {
            let world = GameWorld(seed: 72)
            world.enter(RoomGenerator.make(seed: 72, number: 6))
            var bell = world.enemies[0]
            for expected in [EventKind.bellAim, .bellSweep, .bellRing] {
                bell.health = frenzied ? bell.maxHealth / 2 : bell.maxHealth
                bell.timer = 0
                world.shots.removeAll()
                _ = world.drainEvents()
                world.boss(&bell)
                let tell = world.drainEvents().first { $0.kind == expected }
                XCTAssertNotNil(tell)
                XCTAssertEqual(tell?.target != nil, expected != .bellRing)
                XCTAssertGreaterThan(bell.warning, 0.7)
                XCTAssertTrue(world.shots.isEmpty)
                let lanes = bell.bellSweepLanes, angles = bell.bellRingAngles
                // Crossing half health cannot alter a phrase already advertised.
                bell.health = 1
                while bell.warning > 0 { world.boss(&bell) }
                switch expected {
                case .bellAim:
                    XCTAssertEqual(world.shots.count, frenzied ? 5 : 3)
                case .bellSweep:
                    XCTAssertEqual(lanes.count, frenzied ? 2 : 1)
                    XCTAssertEqual(Set(lanes), Set(world.shots.map(\.position.y)))
                default:
                    XCTAssertEqual(angles.count, frenzied ? 11 : 8)
                    XCTAssertEqual(angles.count, world.shots.count)
                    for (angle, shot) in zip(angles, world.shots) {
                        XCTAssertEqual(shot.velocity.x, cos(angle) * 59, accuracy: 0.000001)
                        XCTAssertEqual(shot.velocity.y, sin(angle) * 59, accuracy: 0.000001)
                    }
                }
            }
        }
    }

    private struct CabinetBot {
        struct Leg { let from, to: Int; let launch: Double }
        var direction = 1.0, held = 0, nextJump = 0
        var leg: Leg?, inFlight = false, destination = -1, lastRoom = 0
        var observedKills = -1, progressRoom = 0, lastKillTime = 0.0

        func route(_ room: Room, from start: Platform, to goal: Int) -> Leg? {
            var seen: Set<Int> = [start.id]
            var queue: [(Platform,Leg?)] = [(start,nil)], head = 0
            while head < queue.count {
                let (p,first) = queue[head]; head += 1
                for b in room.platforms where !seen.contains(b.id) {
                    guard let launch = RoomValidator.jumpOrigin(from:p,on:b,in:room) else { continue }
                    let lead = first ?? Leg(from:p.id,to:b.id,launch:launch)
                    if b.id == goal { return lead }
                    queue.append((b,lead)); seen.insert(b.id)
                }
            }
            return nil
        }

        mutating func relayStroke(_ game: GameWorld, lamp: RelayLamp) -> GameInput {
            let player = game.player
            func steer(_ x: Double) -> Double { max(-1,min(1,(x - player.position.x)/9)) }
            if destination != lamp.id || game.room.number != lastRoom {
                destination = lamp.id; lastRoom = game.room.number; leg = nil; inFlight = false
            }
            if !player.grounded {
                let x = leg.map { leg in
                    let landing = game.room.platforms[leg.to]
                    return landing.origin(at: game.roomTime).x + landing.width / 2
                } ?? lamp.position.x
                return GameInput(move:steer(x),jumpHeld:inFlight)
            }
            if inFlight { leg = nil; inFlight = false; return GameInput() }
            guard let shelf = game.room.platforms.first(where: {
                $0.supports(player.position, halfWidth: Tuning.halfWidth, at: game.roomTime)
            }) else { return GameInput() }
            if shelf.id == lamp.id { return GameInput(move:steer(lamp.position.x)) }
            if leg?.from != shelf.id { leg = route(game.room,from:shelf,to:lamp.id) }
            guard let leg else {
                let escape = shelf.x < 5 ? 1.0 : (shelf.right > 315 || player.position.x < shelf.x + shelf.width/2 ? -1.0 : 1.0)
                return GameInput(move:escape)
            }
            let launch = leg.launch + (shelf.origin(at: game.roomTime).x - shelf.x)
            if abs(launch - player.position.x) > 1.5 || abs(player.velocity.x) > 18 { return GameInput(move:steer(launch)) }
            inFlight = true
            let to = game.room.platforms[leg.to]
            return GameInput(move:steer(to.x + to.width / 2),jumpHeld:true,jumpPressed:true)
        }
        mutating func navigation(_ game: GameWorld) -> GameInput {
            if game.room.objective == .relay, let lamp = game.lamps.first(where: { !$0.lit }) { return relayStroke(game,lamp:lamp) }
            if observedKills != game.stats.kills || progressRoom != game.room.number {
                observedKills = game.stats.kills; progressRoom = game.room.number; lastKillTime = game.roomTime
            }
            // Interrupt a repeating patrol if it leaves a distant gunner alive.
            // The bot navigates a reachable shelf by pressing the same controls.
            if game.roomTime - lastKillTime > 8,
               let target = game.enemies.first(where: { $0.marked }) ?? game.enemies.first {
                let shelfID = target.kind == .bellkeeper ? game.room.platforms.min(by: {
                    abs($0.y - target.position.y + 36) < abs($1.y - target.position.y + 36)
                })!.id : target.platformID
                let site = RelayLamp(id:shelfID,position:target.position)
                return relayStroke(game,lamp:site)
            }
            if game.player.position.x < 30 { direction = 1 }
            if game.player.position.x > 290 { direction = -1 }
            held = max(0,held - 1); nextJump = max(0,nextJump - 1)
            if game.player.grounded && held == 0 && nextJump == 0 { held = 39; nextJump = 45 }
            return GameInput(move:direction,jumpHeld:held > 0)
        }
        mutating func stroke(_ game: GameWorld) -> GameInput {
            // The native control deck is withdrawn throughout the performance.
            // Resume the bot's cadence with the first playable simulation step.
            if game.bellSequenceActive { return GameInput() }
            var input = navigation(game)
            guard game.rushReadyFraction >= 1, game.room.objective != .relay else { return input }
            let center = game.player.center
            // Read incoming shots first. Move into the bolt to send it home;
            // otherwise spend the burst on a foe crossing the same altitude.
            let incoming = game.shots.first { shot in
                guard shot.kind == .wave || shot.kind == .hostile else { return false }
                let delta = shot.position - center
                return abs(delta.x) < 32 && abs(delta.y) < 9 && delta.x * shot.velocity.x <= 0
            }
            let foe = game.enemies.first {
                let delta = $0.position - center
                return $0.emerging <= 0 && abs(delta.x) < 46 && abs(delta.y) < $0.radius + 4
            }
            if let x = incoming?.position.x ?? foe?.position.x {
                input.move = x < center.x ? -1 : 1
                input.rushPressed = true
            }
            return input
        }
        func draft(_ game: GameWorld) {
            if game.player.health == 1 && game.choices.contains(.heartglass) {
                game.choose(.heartglass)
                return
            }
            let priorities: [UpgradeID] = [.thornCrown,.sapMagnet,.forkedWick,.afterburn,.arcSpool,.satellite,.ward,.overclock,.blastSole,.glasswing,.silkSpring,.ricochet,.heartglass]
            game.choose(priorities.first(where: game.choices.contains) ?? game.choices[0])
        }
    }

    func testFullRunThroughBossesDraftsDeathAndRestart() {
        let w = GameWorld(seed:0)
        var bot = CabinetBot(), seen = Set<EventKind>(), peakShots = 0
        for _ in 0..<30000 {
            if w.phase == .defeated { break }
            if w.phase == .draft {
                XCTAssertEqual(w.choices.count,3); XCTAssertEqual(Set(w.choices).count,3)
                bot.draft(w)
            }
            let input = bot.stroke(w)
            w.advance(seconds:1.0/60,input:input)
            seen.formUnion(w.drainEvents().map(\.kind)); peakShots = max(peakShots,w.shots.count)
        }
        XCTAssertEqual(w.phase,.defeated); XCTAssertGreaterThanOrEqual(w.stats.bosses,1)
        for event: EventKind in [.bossIntro,.bossDefeat,.roomEnter,.roomClear,.death,.upgrade,.coin,.fire,.hit,.kill,.jump,.land,.rush,.parry] {
            XCTAssertTrue(seen.contains(event),"missing \(event)")
        }
        XCTAssertLessThanOrEqual(peakShots,Tuning.maxShots); XCTAssertTrue(w.isValidSnapshot)
        let restart = GameWorld(seed:w.seed); XCTAssertEqual(restart.stats.roomsCleared,0); XCTAssertEqual(restart.room.number,1)
        print("Public-input run: \(w.stats.roomsCleared) rooms, \(w.stats.kills) kills, \(w.stats.bosses) bells in \(Int(w.stats.elapsed)) simulation seconds.")
    }

    func testFortyFiveMinuteArcadeSessionUsingOrdinaryInputs() {
        let frames = 45 * 60 * 60
        var game = GameWorld(seed:0), bot = CabinetBot(), restarts = 0, cleared = 0, bosses = 0
        var completedJourneys = 0
        for frame in 0..<frames {
            if game.phase.isFinished {
                if game.phase == .victory { completedJourneys += 1 }
                cleared += game.stats.roomsCleared; bosses += game.stats.bosses
                restarts += 1; game = GameWorld(seed:UInt64(restarts)); bot = CabinetBot()
            }
            if game.phase == .draft { bot.draft(game) }
            let input = bot.stroke(game)
            game.advance(seconds:1.0/60,input:input)
            _ = game.drainEvents()
            if frame.isMultiple(of:120) {
                XCTAssertTrue(game.isValidSnapshot)
                XCTAssertLessThanOrEqual(game.shots.count,Tuning.maxShots)
            }
        }
        cleared += game.stats.roomsCleared; bosses += game.stats.bosses
        if game.phase == .victory { completedJourneys += 1 }
        XCTAssertGreaterThan(restarts,0); XCTAssertGreaterThan(cleared,40); XCTAssertGreaterThan(bosses,2)
        XCTAssertGreaterThan(completedJourneys, 0)
        print("45-minute input session: \(restarts) restarts, \(cleared) room clears, \(bosses) boss victories, \(completedJourneys) complete journeys.")
    }

    func testSaturatedEncounterBudgetAndBoundedEffects() {
        let w = GameWorld(seed:100)
        w.player.invulnerability = 10000
        for id in UpgradeID.allCases where !id.consumable { w.upgrades[id] = id.maxRank }
        w.shieldCharges = 2; w.enemies.removeAll()
        let slots = w.room.platforms
        var durations: [UInt64] = []
        let samples = 2500
        var peakEnemies = 0, peakShots = 0, peakCoins = 0
        for frame in 0..<samples {
            // Refill up to the shipping limits before each 60Hz frame. The
            // timed region measures only the public advance path.
            while w.enemies.count < Tuning.maxEnemies {
                let p = slots[w.enemies.count % slots.count]
                let s = Spawn(kind:[EnemyKind.moth,.sentry,.charger,.hopper][w.serial % 4],position:Vec2(p.x + p.width/2,p.y + 6),platformID:p.id)
                w.addEnemy(s,elite:true,emerging:0)
            }
            for i in w.shots.count..<Tuning.maxShots {
                let kind: ShotKind = i.isMultiple(of:2) ? .hostile : .ember
                let pos = Vec2(Double((i*47 + frame)%311 + 4),Double((i*23 + frame)%213 + 16))
                w.shoot(kind,from:pos,velocity:Vec2(i.isMultiple(of:3) ? 97 : -97,19),power:2,life:1.2,banks:2)
            }
            while w.coins.count < Tuning.maxCoins {
                let n = w.coins.count
                w.coins.append(Coin(id:w.nextID(),position:Vec2(Double(n*31 % 310 + 4),Double(n*23 % 192 + 17)),velocity:Vec2(1,0)))
            }
            peakEnemies = max(peakEnemies,w.enemies.count); peakShots = max(peakShots,w.shots.count); peakCoins = max(peakCoins,w.coins.count)
            let before = DispatchTime.now().uptimeNanoseconds
            w.advance(seconds:1.0/60,input:GameInput(move:sin(Double(frame)*0.009),jumpHeld:frame%72 < 39))
            durations.append(DispatchTime.now().uptimeNanoseconds - before)
            XCTAssertLessThanOrEqual(w.shots.count,Tuning.maxShots)
            XCTAssertLessThanOrEqual(w.coins.count,Tuning.maxCoins)
            XCTAssertLessThanOrEqual(w.drainEvents().count,128)
        }
        XCTAssertEqual(peakEnemies,14); XCTAssertEqual(peakShots,96); XCTAssertEqual(peakCoins,64)
        XCTAssertEqual(w.phase,.playing)
        let sorted = durations.sorted()
        let mean = Double(durations.reduce(0,+)) / Double(samples) / 1_000_000
        let p99 = Double(sorted[samples * 99 / 100]) / 1_000_000
        print("Saturated model: \(samples) 60Hz frames, 14 enemies, 96 projectiles, 64 grains; mean \(mean) ms, p99 \(p99) ms.")
    }

    func testRelayRequiresAllLampsAndWardenDismissesSurvivingEscorts() {
        let relay = GameWorld(seed:21)
        relay.enter(RoomGenerator.make(seed:21,number:2))
        XCTAssertEqual(relay.room.objective,.relay); XCTAssertEqual(relay.lamps.count,3)
        relay.enemies.removeAll()
        for _ in 0..<180 { relay.advance(seconds:1.0/60,input:GameInput()) }
        XCTAssertEqual(relay.phase,.playing)
        var bot = CabinetBot()
        for _ in 0..<1800 {
            if relay.phase == .draft { break }
            relay.advance(seconds:1.0/60,input:bot.stroke(relay))
        }
        XCTAssertEqual(relay.phase,.draft); XCTAssertTrue(relay.lamps.allSatisfy(\.lit))
        XCTAssertEqual(relay.stats.coins,9)
        let warden = GameWorld(seed:21)
        warden.enter(RoomGenerator.make(seed:21,number:4))
        XCTAssertEqual(warden.room.objective,.warden); XCTAssertTrue(warden.enemies[0].marked)
        let before = warden.enemies.count; XCTAssertGreaterThan(before,1)
        warden.enemies[0].health = 0
        for _ in 0..<100 { warden.advance(seconds:1.0/60,input:GameInput()) }
        XCTAssertEqual(warden.phase,.draft); XCTAssertEqual(warden.stats.kills,1)
        XCTAssertEqual(warden.stats.coins,6)
    }

    func testPhaseChangeSummonsAtSafeDistanceAndOffersReward() {
        let w = GameWorld(seed:111)
        w.enter(RoomGenerator.make(seed:111,number:6))
        w.finishBellEntrance()
        let boss = w.enemies[0]; w.enemies[0].health = boss.maxHealth / 2
        w.advance(seconds:Tuning.step,input:GameInput())
        XCTAssertTrue(w.bossRetinue); XCTAssertTrue(w.enemies.contains { $0.kind == .moth && $0.emerging > 0 })
        for e in w.enemies where e.emerging > 0 { XCTAssertGreaterThan((e.position - w.player.center).lengthSquared,60*60) }
        for i in w.enemies.indices { w.enemies[i].health = 0 }
        w.player.health = 1
        for _ in 0..<230 { w.advance(seconds:1.0/60,input:GameInput()) }
        XCTAssertEqual(w.phase,.draft); XCTAssertEqual(w.stats.bosses,1); XCTAssertEqual(w.player.health,3)
        XCTAssertEqual(w.choices.count,3)
    }
}
