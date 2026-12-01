import XCTest
@testable import RushCore

final class SimulationTests: XCTestCase {
    private let floor = Platform(id:0,x:0,y:13,width:320)

    func testJumpHeightCutAirControlAndPreciseLanding() {
        func jump(heldFor: Int) -> (Double, Player) {
            var p = Player(position:Vec2(20,13)); p.buffered = Tuning.jumpBuffer
            var apex = 0.0
            for i in 0..<165 {
                _ = p.step(axis:1,held:i < heldFor,platforms:[floor],bonusJumps:0)
                apex = max(apex,p.position.y - 13)
            }
            return (apex,p)
        }
        let full = jump(heldFor:125), tap = jump(heldFor:4)
        XCTAssertGreaterThan(full.0,59); XCTAssertLessThan(full.0,65)
        XCTAssertLessThan(tap.0,full.0 * 0.55)
        XCTAssertEqual(full.1.position.y,13); XCTAssertTrue(full.1.grounded)
        XCTAssertGreaterThan(full.1.position.x,180)
        var p = full.1
        for _ in 0..<14 { _ = p.step(axis:-1,held:false,platforms:[floor],bonusJumps:0) }
        XCTAssertLessThan(p.velocity.x,0)
        for _ in 0..<20 { _ = p.step(axis:0,held:false,platforms:[floor],bonusJumps:0) }
        XCTAssertEqual(p.velocity.x,0)
    }

    func testCoyoteWindowBufferedLandingAndAirJumpLimit() {
        let upper = Platform(id:1,x:60,y:57,width:40)
        var p = Player(position:Vec2(103,57)); p.velocity.x = Tuning.runSpeed
        for _ in 0..<5 { _ = p.step(axis:1,held:true,platforms:[floor,upper],bonusJumps:0) }
        XCTAssertFalse(p.grounded); p.buffered = Tuning.jumpBuffer
        if case .jumped = p.step(axis:1,held:true,platforms:[floor,upper],bonusJumps:0) {} else { XCTFail("expected coyote jump") }
        var late = Player(position:Vec2(160,65)); late.grounded = false; late.coyote = 0; late.velocity.y = -30; late.buffered = Tuning.jumpBuffer
        _ = late.step(axis:0,held:true,platforms:[floor],bonusJumps:0)
        XCTAssertLessThan(late.velocity.y,0)
        var fall = Player(position:Vec2(160,15)); fall.grounded = false; fall.coyote = 0; fall.velocity.y = -180; fall.buffered = Tuning.jumpBuffer
        for _ in 0..<5 { _ = fall.step(axis:0,held:true,platforms:[floor],bonusJumps:1) }
        XCTAssertGreaterThan(fall.velocity.y,220)
        for _ in 0..<18 { _ = fall.step(axis:0,held:true,platforms:[floor],bonusJumps:1) }
        fall.buffered = Tuning.jumpBuffer
        _ = fall.step(axis:0,held:true,platforms:[floor],bonusJumps:1)
        XCTAssertEqual(fall.airJumps,0); XCTAssertGreaterThan(fall.velocity.y,270)
        fall.velocity.y = -50; fall.buffered = Tuning.jumpBuffer
        _ = fall.step(axis:0,held:true,platforms:[floor],bonusJumps:1)
        XCTAssertLessThan(fall.velocity.y,0)
    }

    func testHighSpeedOneWayCollisionFloorAndWorldBounds() {
        let shelf = Platform(id:1,x:64,y:90,width:56)
        XCTAssertEqual(Player.landing(from:Vec2(82,155),to:Vec2(93,2),platforms:[floor,shelf],halfWidth:4)?.id,1)
        XCTAssertNil(Player.landing(from:Vec2(85,70),to:Vec2(86,110),platforms:[shelf],halfWidth:4))
        XCTAssertNil(Player.landing(from:Vec2(140,110),to:Vec2(145,70),platforms:[shelf],halfWidth:4))
        var p = Player(position:Vec2(319,13))
        for _ in 0..<12 { _ = p.step(axis:1,held:false,platforms:[floor],bonusJumps:0) }
        XCTAssertEqual(p.position.x,316); XCTAssertEqual(p.velocity.x,0)
        p.position = Vec2(75,92); p.velocity.y = -999
        _ = p.step(axis:0,held:false,platforms:[floor,shelf],bonusJumps:0)
        XCTAssertTrue(p.grounded); XCTAssertEqual(p.position.y,90)
        p.position.y = Tuning.height - Tuning.bodyHeight - 4; p.velocity.y = 250; p.grounded = false
        _ = p.step(axis:0,held:true,platforms:[floor,shelf],bonusJumps:2)
        XCTAssertLessThanOrEqual(p.position.y + Tuning.bodyHeight,Tuning.height - 4)
        XCTAssertEqual(p.velocity.y,0)
    }

    func testPresentationRatesEquivalentAndTapBeforeTickPreserved() {
        func play(at hz: Int) -> GameWorld {
            let g = GameWorld(seed:31)
            for frame in 0..<(hz * 3) {
                g.advance(seconds:1.0 / Double(hz),input:GameInput(move:frame < hz * 2 ? 1 : -1,jumpHeld:frame < hz))
            }
            return g
        }
        let a = play(at:30), b = play(at:60), c = play(at:120)
        XCTAssertEqual(a.player.position,b.player.position); XCTAssertEqual(a.player.position,c.player.position)
        XCTAssertEqual(a.stats,b.stats); XCTAssertEqual(a.stats,c.stats)
        let w = GameWorld(seed:1)
        w.advance(seconds:0.001,input:GameInput(jumpHeld:true,jumpPressed:true))
        w.advance(seconds:0.012,input:GameInput())
        XCTAssertGreaterThan(w.player.position.y,w.room.start.y)
        let before = w.stats.elapsed
        w.advance(seconds:999,input:GameInput())
        XCTAssertLessThanOrEqual(w.stats.elapsed - before,Tuning.maxFrame + Tuning.step)
        w.advance(seconds:0.001,input:GameInput(jumpPressed:true)); w.cancelInput()
        XCTAssertFalse(w.pendingJump)
        let elapsed = w.stats.elapsed
        w.advance(seconds:.nan,input:GameInput(move:.nan))
        XCTAssertEqual(w.stats.elapsed,elapsed)
    }

    func testThreeThousandSeededRoomsHavePhysicalRoutes() {
        let start = Date()
        var variants = Set<[Double]>()
        for i in 0..<3072 {
            let room = RoomGenerator.make(seed:UInt64(i),number:i % 31 + 1)
            XCTAssertEqual(RoomValidator.issues(in:room), [], "seed \(i) room \(room.number)")
            variants.insert(room.platforms.flatMap { [$0.x,$0.width] })
            if i < 100 { XCTAssertEqual(room,RoomGenerator.make(seed:UInt64(i),number:room.number)) }
        }
        XCTAssertGreaterThan(variants.count,2000)
        print("Validated 3072 rooms, \(variants.count) distinct platform layouts in \(Date().timeIntervalSince(start))s.")
    }

    func testValidatorRejectsImpossibleShelfSpawnAndOverlap() {
        let impossible = Platform(id:1,x:80,y:140,width:70)
        let bad = Room(number:1,name:"test",biome:.brass,isBoss:false,platforms:[floor,impossible,Platform(id:2,x:110,y:140,width:60)],hazards:[],spawns:[Spawn(kind:.crawler,position:Vec2(35,19),platformID:0)],start:Vec2(28,13))
        let issues = RoomValidator.issues(in:bad)
        XCTAssertTrue(issues.contains("unreachable shelf"))
        XCTAssertTrue(issues.contains("overlapping shelves"))
        XCTAssertTrue(issues.contains("unsafe enemy spawn"))
    }

    func testDraftStackLimitsThreeChoicesAndRepeatedEndlessRewards() {
        let w = GameWorld(seed:39,character:.fern)
        XCTAssertEqual(w.upgrades[.silkSpring],1)
        for id in UpgradeID.allCases where !id.consumable { w.upgrades[id] = id.maxRank }
        for _ in 0..<20 {
            w.draft(); let options = w.choices
            XCTAssertEqual(Set(options),Set([.heartglass,.bounty,.quickmatch]))
            let room = w.room.number
            w.choose(.blastSole); XCTAssertEqual(w.room.number,room)
            w.choose(options[0]); XCTAssertEqual(w.room.number,room + 1)
            XCTAssertTrue(w.choices.isEmpty); XCTAssertEqual(w.phase,.playing)
            w.choose(options[0]); XCTAssertEqual(w.room.number,room + 1)
        }
    }

    func testCombatSynergiesShieldStompAndLethalDamage() {
        let w = GameWorld(seed:109)
        let p = w.room.platforms[0]
        w.enemies.removeAll()
        for offset in [0.0,20.0] {
            w.addEnemy(Spawn(kind:.crawler,position:Vec2(124+offset,19),platformID:p.id),elite:false,emerging:0)
        }
        w.upgrades[.arcSpool] = 1; w.upgrades[.blastSole] = 1
        w.player.position = Vec2(124,23); w.player.velocity.y = -100
        w.updateContacts(previous:Vec2(124,29))
        XCTAssertGreaterThan(w.player.velocity.y,0)
        _ = w.player.step(axis:0,held:false,platforms:[p],bonusJumps:0)
        XCTAssertGreaterThan(w.player.velocity.y,Tuning.cutSpeed)
        w.resolveDeaths()
        XCTAssertEqual(w.stats.kills,2)
        w.upgrades[.satellite] = 1; w.shieldCharges = 1; w.player.invulnerability = 0
        let h = w.player.health; w.hurt(from:Vec2())
        XCTAssertEqual(w.shieldCharges,0); XCTAssertEqual(w.player.health,h)
        w.hurt(from:Vec2()); XCTAssertEqual(w.player.health,h)
        for _ in 0..<h { w.player.invulnerability = 0; w.hurt(from:Vec2()) }
        XCTAssertEqual(w.phase,.defeated)
        let elapsed = w.stats.elapsed; w.advance(seconds:1,input:GameInput())
        XCTAssertEqual(w.stats.elapsed,elapsed)
        XCTAssertEqual(w.drainEvents().filter { $0.kind == .death }.count,1)
    }

    func testCodableRoundTripResumesIdenticalSimulation() throws {
        let first = GameWorld(seed:876,character:.cinder)
        for frame in 0..<160 {
            first.advance(seconds:1.0/60,input:GameInput(move:0.6,jumpHeld:frame < 80))
        }
        XCTAssertTrue(first.isValidSnapshot)
        let copy = try JSONDecoder().decode(GameWorld.self,from:JSONEncoder().encode(first))
        XCTAssertTrue(copy.isValidSnapshot)
        for frame in 0..<250 {
            let input = GameInput(move:-0.7,jumpHeld:frame % 64 < 35)
            first.advance(seconds:1.0/60,input:input); copy.advance(seconds:1.0/60,input:input)
        }
        XCTAssertEqual(first.stats,copy.stats); XCTAssertEqual(first.player.position,copy.player.position)
        XCTAssertEqual(first.enemies.map(\.position),copy.enemies.map(\.position))
        XCTAssertEqual(first.drainEvents().map(\.kind),copy.drainEvents().map(\.kind))
        copy.serial = -1; XCTAssertFalse(copy.isValidSnapshot)
    }
}
