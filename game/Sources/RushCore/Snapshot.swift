import Foundation

extension GameWorld {
    /// Semantic checks for a decoded checkpoint before it enters the render or
    /// simulation loop. Permanent progress is stored separately from this run.
    public var isValidSnapshot: Bool {
        guard room.castleArea == nil, (1...10_000_000).contains(room.number), room.platforms.count <= 32, room.spawns.count <= Tuning.maxEnemies,
              room.hazards.count <= 8, room.platforms.first?.id == 0, !room.platforms.isEmpty,
              player.maxHealth > 0 && player.maxHealth <= 12, (0...player.maxHealth).contains(player.health),
              player.position.x.isFinite && player.position.y.isFinite,
              (0...Tuning.width).contains(player.position.x), (0...Tuning.height + 30).contains(player.position.y),
              player.velocity.x.isFinite, player.velocity.y.isFinite,
              roomTime >= 0, stats.elapsed >= 0,
              [stats.roomsCleared,stats.kills,stats.coins,stats.bosses].allSatisfy({ (0...Int.max / 4).contains($0) }),
              (0...stats.coins).contains(spentPollen ?? 0),
              (-Tuning.step...Tuning.maxFrame).contains(remainder), (-Tuning.step...0.25).contains(freeze),
              (0...2).contains(player.airJumps), (0...UpgradeID.ward.maxRank + 1).contains(shieldCharges), (0..<12).contains(healingGrains ?? 0),
              (0...Tuning.jumpBuffer).contains(player.buffered), (0...Tuning.coyote).contains(player.coyote),
              serial >= 0 && serial < Int.max / 2,
              shots.count <= Tuning.maxShots, enemies.count <= Tuning.maxEnemies, coins.count <= Tuning.maxCoins,
              choices.count <= 3, events.count <= 128, upgrades.count <= UpgradeID.allCases.count,
              upgrades.allSatisfy({ !$0.key.consumable && (1...$0.key.maxRank).contains($0.value) }),
              (phase == .defeated) == (player.health == 0), phase != .draft || (choices.count == 3 && Set(choices).count == 3) else { return false }
        if let remaining = bellEntranceRemaining {
            guard room.isBoss, phase == .playing, bellFarewell == nil,
                  remaining > 0, remaining <= Self.bellEntranceDuration,
                  enemies.contains(where: { $0.kind == .bellkeeper }) else { return false }
        }
        if phase == .chapterComplete {
            guard endsAtGuardian == true, room.isBoss, enemies.isEmpty, choices.isEmpty,
                  bellFarewell == nil, bellEntranceRemaining == nil else { return false }
        }
        if phase == .victory {
            guard room.number >= JourneyWorld.finalRoom, room.isBoss, room.journeyWorld == .dungeons, enemies.isEmpty,
                  choices.isEmpty, bellFarewell == nil, bellEntranceRemaining == nil else { return false }
        }
        if let chapter = room.chapter, chapter != JourneyWorld.at(room: room.number) { return false }
        if let farewell = bellFarewell {
            guard room.isBoss, phase == .playing, enemies.isEmpty, farewell.position.x.isFinite,
                  farewell.position.y.isFinite, farewell.remaining > 0,
                  farewell.remaining <= Self.bellFarewellDuration else { return false }
            if let facing = farewell.facing, abs(facing) != 1 { return false }
        }
        if let rush = player.rush {
            guard (0...Tuning.rushDuration).contains(rush.active), (0...Tuning.rushRecovery).contains(rush.recovery),
                  (0...Tuning.jumpBuffer).contains(rush.buffered), abs(rush.direction) == 1,
                  rush.struck.count <= Tuning.maxEnemies * 2,
                  rush.struck.allSatisfy({ $0 > 0 && $0 <= serial }) else { return false }
        }
        if room.objective == .relay {
            guard lamps.count == 3, lamps.map(\.id) == room.lampSites.map(\.id), lamps.map(\.position) == room.lampSites.map(\.position) else { return false }
        } else if !lamps.isEmpty { return false }
        for (i,p) in room.platforms.enumerated() where p.id != i || p.x < 0 || p.y < 0 || p.width < 12 || p.right > Tuning.width + 0.001 { return false }
        var ids = Set<Int>()
        for e in enemies {
            guard room.platforms.indices.contains(e.platformID), e.maxHealth > 0, (1...e.maxHealth).contains(e.health),
                  e.id > 0 && e.id <= serial, ids.insert(e.id).inserted else { return false }
            if let tell = e.bellTell {
                guard e.kind == .bellkeeper, e.warning > 0, tell.floor == room.start.y, tell.rotation.isFinite else { return false }
            }
            if let tell = e.journeyTell {
                guard room.journeyWorld != .works,
                      e.kind == .bellkeeper || e.kind == room.journeyWorld.signatureKind,
                      tell.isValid else { return false }
            }
        }
        for s in shots where s.id <= 0 || s.id > serial || !ids.insert(s.id).inserted { return false }
        for c in coins where c.id <= 0 || c.id > serial || !ids.insert(c.id).inserted { return false }
        return true
    }
}
