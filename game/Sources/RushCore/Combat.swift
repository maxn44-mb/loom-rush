import Foundation

extension GameWorld {
    func nearest(to position: Vec2, within range: Double, excluding id: Int = -1) -> Int? {
        var best: Int?, distance = range * range
        for i in enemies.indices where enemies[i].health > 0 && enemies[i].emerging <= 0 && enemies[i].id != id {
            let squared = (enemies[i].position - position).lengthSquared
            if squared <= distance { best = i; distance = squared }
        }
        return best
    }
    func shoot(_ kind: ShotKind, from position: Vec2, velocity: Vec2, power: Int, life: Double, banks: Int = 0, sourceID: Int? = nil) {
        guard shots.count < Tuning.maxShots else { return }
        let r: Double = kind == .wave ? 4.5 : kind == .hostile ? 3.1 : 2
        shots.append(Shot(id: nextID(), position: position, velocity: velocity, kind: kind, radius: r, life: life, power: power, banks: banks, sourceID: sourceID))
    }
    func updateGun() {
        gunTimer -= Tuning.step; orbitTimer -= Tuning.step
        if gunTimer <= 0, !player.isRushing, let i = nearest(to: player.center, within:Tuning.needleReach),
           !approachingStomp(on: enemies[i]) {
            let origin = player.center + Vec2(0,1)
            let direction = (enemies[i].position - origin).unit
            let split = rank(.forkedWick)
            for k in 0...split {
                let angle = k == 0 ? 0 : (k == 1 ? 0.115 : -0.115)
                shoot(.needle, from: origin, velocity: direction.rotated(angle) * Tuning.needleSpeed,
                      power: 1 + rank(.thornCrown) * 2 + bonusPower, life: 1.2, banks: rank(.ricochet))
            }
            emit(.fire, origin, to: enemies[i].position)
            gunTimer = Tuning.needleInterval * (rapidTime > 0 ? 0.5 : 1)
        }
        if orbitTimer <= 0 {
            for location in orbits {
                if let i = nearest(to: location, within: 12) { strike(i,power:2); emit(.spark,location) }
            }
            orbitTimer = 0.19
        }
    }

    private func approachingStomp(on enemy: Enemy) -> Bool {
        guard player.velocity.y < 0 else { return false }
        let drop = player.position.y - enemy.position.y - enemy.radius
        guard (0...24).contains(drop) else { return false }
        let remaining = (sqrt(player.velocity.y * player.velocity.y + 2 * Tuning.gravity * drop) + player.velocity.y) / Tuning.gravity
        let separation = player.position.x - enemy.position.x + (player.velocity.x - enemy.velocity.x) * remaining
        return abs(separation) < Tuning.halfWidth + enemy.radius
    }
    func strike(_ index: Int, power: Int, piercing: Bool = false) {
        guard enemies.indices.contains(index), enemies[index].health > 0, enemies[index].emerging <= 0 else { return }
        let armored = enemies[index].kind == .bellkeeper && enemies[index].warning <= 0 && !piercing
        enemies[index].health -= armored ? min(2,power) : power; enemies[index].flash = 0.09
        if enemies[index].kind == .crawler || enemies[index].kind == .charger {
            let shelf = room.platforms[enemies[index].platformID]
            let force = enemies[index].position.x < player.center.x ? -2.5 : 2.5
            enemies[index].position.x = min(shelf.right - enemies[index].radius,max(shelf.x + enemies[index].radius,enemies[index].position.x + force))
        }
        emit(.hit, enemies[index].position)
    }
    func arc(from i: Int) {
        let level = rank(.arcSpool)
        guard level > 0, let target = nearest(to: enemies[i].position, within: 48 + Double(13 * level), excluding: enemies[i].id) else { return }
        emit(.spark, enemies[i].position, to: enemies[target].position)
        strike(target, power: level)
    }
    func impact() {
        let level = rank(.blastSole)
        guard level > 0 else { return }
        let radius = Double(28 + 11 * level)
        emit(.pulse,player.position); freeze = max(freeze,0.017)
        for i in enemies.indices where enemies[i].health > 0 && (enemies[i].position - player.position).lengthSquared < radius * radius {
            strike(i,power:level + 1); arc(from:i)
        }
    }
    func updateShots() {
        for i in shots.indices {
            var shot = shots[i]
            shot.life -= Tuning.step
            guard shot.life > 0 else { shots[i] = shot; continue }
            shot.position = shot.position + shot.velocity * Tuning.step
            if shot.kind == .hostile || shot.kind == .wave {
                if shot.banks > 0, shot.kind == .hostile, shot.position.x <= 2 || shot.position.x >= Tuning.width - 2 {
                    shot.position.x = min(Tuning.width - 2, max(2, shot.position.x))
                    shot.velocity.x *= -1
                    shot.banks -= 1
                    emit(.spark, shot.position)
                }
                let reach = 9 + shot.radius
                if player.isRushing && (shot.position - player.center).lengthSquared <= reach * reach {
                    returnShot(&shot)
                } else if abs(shot.position.x - player.center.x) < Tuning.halfWidth + shot.radius - 0.5 &&
                    abs(shot.position.y - player.center.y) < 5.5 + shot.radius {
                    hurt(from:shot.position); shot.life = 0
                }
            } else {
                // A shot advances less than two units per tick, below the minimum
                // combined hit radius. Needles cannot tunnel through a moving foe.
                for j in enemies.indices where enemies[j].health > 0 && enemies[j].emerging <= 0 {
                    let r = enemies[j].radius + shot.radius
                    if (shot.position - enemies[j].position).lengthSquared <= r * r {
                        strike(j,power:shot.power, piercing:shot.kind == .shard)
                        if shot.kind == .needle { arc(from:j) }
                        shot.life = 0; break
                    }
                }
                if shot.life > 0 && shot.banks > 0 && (shot.position.x < 2 || shot.position.x > 318 || shot.position.y > 277 || shot.position.y < room.start.y) {
                    shot.banks -= 1
                    if shot.position.x < 2 || shot.position.x > 318 { shot.velocity.x *= -1 }
                    if shot.position.y > 277 || shot.position.y < room.start.y { shot.velocity.y *= -1 }
                    shot.position.x = min(318,max(2,shot.position.x))
                    shot.position.y = min(277,max(room.start.y,shot.position.y))
                    if let target = nearest(to: shot.position, within: 183) {
                        shot.velocity = (enemies[target].position - shot.position).unit * 215
                    }
                    emit(.spark,shot.position)
                }
            }
            if shot.position.x < -8 || shot.position.x > 328 || shot.position.y < 0 || shot.position.y > 288 { shot.life = 0 }
            shots[i] = shot
        }
        shots.removeAll { $0.life <= 0 }
    }

    private func returnShot(_ shot: inout Shot) {
        let source = enemies.firstIndex { $0.id == shot.sourceID && $0.health > 0 && $0.emerging <= 0 }
        let target = source ?? nearest(to: shot.position, within: Tuning.width)
        var direction = Vec2(player.facing, 0)
        if let target {
            let foe = enemies[target]
            let travel = min(0.2, sqrt((foe.position - shot.position).lengthSquared) / 245)
            let aim = foe.position + foe.velocity * travel - shot.position
            if aim.lengthSquared > 0.001 { direction = aim.unit }
        }
        shot.kind = .shard; shot.velocity = direction * 245
        shot.power = 4; shot.radius = 3; shot.life = 1.55; shot.sourceID = nil; shot.banks = 0
        emit(.parry, shot.position, to: shot.position + direction * 28)
        freeze = max(freeze, 0.045)
    }

    func updateContacts(previous: Vec2) {
        guard phase == .playing else { return }
        var stomp: Int?, highestCrown = -Double.infinity
        var collision: Vec2?
        for i in enemies.indices where enemies[i].health > 0 && enemies[i].emerging <= 0 {
            let e = enemies[i]
            if abs(e.position.x - player.position.x) >= Tuning.halfWidth + e.radius { continue }
            let top = e.position.y + e.radius
            if previous.y >= top - 2.5 && previous.y > player.position.y && player.position.y <= top + 1 {
                if top > highestCrown { highestCrown = top; stomp = i }
                continue
            }
            guard abs(e.position.y - player.center.y) < 5.2 + e.radius else { continue }
            if player.isRushing {
                if player.rush?.struck.contains(e.id) == false {
                    player.rush?.struck.append(e.id)
                    strike(i, power: 3, piercing: true); freeze = max(freeze, 0.032)
                    if enemies[i].health <= 0, e.kind != .bellkeeper { enemies[i].rushKillDirection = player.facing }
                }
            } else if collision == nil { collision = e.position }
        }
        // Resolve the highest crossed crown before simultaneous side contacts.
        // The rebound must not depend on which overlapping enemy spawned first.
        if let i = stomp {
            let e = enemies[i]
            player.position.y = highestCrown + 1; player.velocity.y = Tuning.stompRebound
            player.grounded = false; player.jumpCanCut = false; player.airJumps = rank(.silkSpring)
            if player.isRushing { player.velocity.x = player.facing * Tuning.runSpeed }
            if rushReadyFraction < 1 { emit(.rushReady, player.position) }
            player.rush?.active = 0; player.rush?.recovery = 0
            strike(i,power:e.kind == .bellkeeper ? 3 : 4)
            emit(.stomp,e.position); freeze = 0.04
            impact()
        } else if let collision { hurt(from: collision) }
        if hazardActive {
            for h in room.hazards where player.position.x >= h.x - 2 && player.position.x <= h.x + h.width + 2 && player.position.y >= h.y - 2 && player.position.y <= h.y + 10 {
                hurt(from:Vec2(h.x + h.width / 2,h.y))
            }
        }
    }
    func hurt(from source: Vec2) {
        guard player.invulnerability <= 0 && phase == .playing else { return }
        player.invulnerability = Tuning.damageGrace
        if shieldCharges > 0 {
            shieldCharges -= 1; emit(.shield,player.center)
            if rank(.satellite) > 0 {
                emit(.pulse,player.center)
                for i in enemies.indices where (enemies[i].position - player.center).lengthSquared <= 52 * 52 { strike(i,power:2) }
            }
            return
        }
        player.health -= 1; player.velocity = Vec2(player.position.x < source.x ? -95 : 95,110)
        player.rush?.active = 0
        player.grounded = false; player.jumpCanCut = false; freeze = 0.05
        emit(.hurt,player.center)
        if player.health <= 0 { player.health = 0; phase = .defeated; emit(.death,player.center) }
    }
    func resolveDeaths() {
        guard enemies.contains(where: { $0.health <= 0 }) else { return }
        let leaderFell = enemies.contains { ($0.marked || $0.kind == .bellkeeper) && $0.health <= 0 }
        for e in enemies where e.health <= 0 {
            let defeated = DefeatedEnemy(id: e.id, kind: e.kind, facing: e.facing, rushDirection: e.rushKillDirection)
            stats.kills += 1; emit(.kill, e.position, defeatedEnemy: defeated); freeze = max(freeze,0.027)
            if e.kind == .bellkeeper {
                stats.bosses += 1
                emit(.bossDefeat,e.position)
                shots.removeAll { $0.kind == .hostile || $0.kind == .wave }
                if phase == .playing {
                    bellFarewell = BellFarewell(position: e.position, remaining: Self.bellFarewellDuration, facing: e.facing)
                    clearBufferedActions()
                }
            }
            let count = e.kind == .bellkeeper ? 9 : (e.marked ? 6 : 2)
            for _ in 0..<count where coins.count < Tuning.maxCoins {
                coins.append(Coin(id:nextID(), position:e.position, velocity:Vec2(rng.between(-35,35),rng.between(40,65))))
            }
            releaseEmbers(from: e)
        }
        enemies.removeAll { $0.health <= 0 }
        if leaderFell { dismissEscorts() }
    }

    private func releaseEmbers(from fallen: Enemy) {
        let count = min(Self.emberCount(at: rank(.afterburn)), Tuning.maxShots - shots.count)
        guard count > 0 else { return }
        let speed = 125.0, lifetime = 0.8
        var bearing = fallen.age
        if let index = nearest(to: fallen.position, within: speed * lifetime) {
            let target = enemies[index]
            let offset = target.position - fallen.position
            let lead = min(0.15, sqrt(offset.lengthSquared) / speed)
            let aim = offset + target.velocity * lead
            bearing = atan2(aim.y, aim.x)
        }
        // Turn the entire burst toward a live target. The first ember can hit
        // it and the remaining embers still cover distinct, evenly spaced lanes.
        for index in 0..<count {
            let angle = bearing + Double(index) * 2 * .pi / Double(count)
            shoot(.ember, from: fallen.position, velocity: Vec2(cos(angle), sin(angle)) * speed,
                  power: 1, life: lifetime, banks: rank(.ricochet))
        }
    }

    static func emberCount(at rank: Int) -> Int { rank == 0 ? 0 : 3 + 2 * rank }

    func collect(_ coin: Coin, fieldPickup: Bool = true) {
        stats.coins += 1; emit(.coin,coin.position)
        if rank(.overclock) > 0 { rapidTime = 1.5 + Double(rank(.overclock)) }
        if fieldPickup && rank(.sapMagnet) > 0 && !enemies.isEmpty {
            let grains = (healingGrains ?? 0) + 1
            if grains == 12 { player.health = min(player.maxHealth, player.health + 1) }
            healingGrains = grains % 12
        }
    }
    func updateCoins(sweepIfClear: Bool = true) {
        let sweeping = sweepIfClear && enemies.isEmpty
        var i = 0
        while i < coins.count {
            var c = coins[i]
            if c.rest, let shelf = room.platforms.first(where: {
                $0.motion != nil && $0.supports(c.position - Vec2(0, 3), halfWidth: 1, at: roomTime - Tuning.step)
            }) {
                c.rest = shelf.isSolid(at: roomTime)
                c.position = c.position + (shelf.origin(at: roomTime) - shelf.origin(at: roomTime - Tuning.step))
            }
            let delta = player.center - c.position
            let r = Tuning.magnetReach + Double(rank(.sapMagnet) * 29)
            if delta.lengthSquared < 9 * 9 { collect(c); coins.remove(at:i); continue }
            if delta.lengthSquared < r * r || sweeping {
                c.velocity = delta.unit * (sweeping ? 245 : 150); c.rest = false
                c.position = c.position + c.velocity * Tuning.step
            } else if !c.rest {
                let old = c.position
                c.velocity.y = max(-180,c.velocity.y - 240 * Tuning.step)
                c.position = c.position + c.velocity * Tuning.step
                c.position.x = max(2,min(318,c.position.x))
                if let p = Player.landing(from: old - Vec2(0,3), to:c.position - Vec2(0,3),platforms:room.platforms,halfWidth:1, time:roomTime) {
                    c.position.y = p.origin(at: roomTime).y + 3; c.velocity = Vec2(); c.rest = true
                }
            }
            coins[i] = c; i += 1
        }
    }
}
