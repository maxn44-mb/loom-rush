import Foundation

enum Motion {
    case none, jumped, landed(Double)
}

extension Player {
    mutating func requestRush(axis: Double) {
        if rush == nil { rush = RushState() }
        rush?.direction = abs(axis) > 0.12 ? (axis < 0 ? -1 : 1) : facing
        rush?.buffered = Tuning.jumpBuffer
    }

    /// A grounded or airborne burst uses the same distance. Catching the fall
    /// at launch lets a player line up a shot or cross a gap after the apex.
    mutating func prepareRush() -> Bool {
        guard var state = rush else { return false }
        let wasActive = state.active > 0
        state.active = max(0, state.active - Tuning.step)
        state.recovery = max(0, state.recovery - Tuning.step)
        if wasActive && state.active == 0 {
            velocity.x = facing * min(abs(velocity.x), Tuning.runSpeed)
        }
        let start = state.buffered > 0 && state.recovery == 0 && state.active == 0
        if start {
            facing = state.direction
            state.active = Tuning.rushDuration
            state.recovery = Tuning.rushRecovery
            state.buffered = 0
            state.struck.removeAll(keepingCapacity: true)
            velocity.y = max(0, velocity.y)
        }
        state.buffered = max(0, state.buffered - Tuning.step)
        rush = state.recovery == 0 && state.active == 0 && state.buffered == 0 ? nil : state
        return start
    }

    /// Sweep the feet relative to both ends of each moving lip during this step.
    static func landing(from a: Vec2, to b: Vec2, platforms: [Platform], halfWidth: Double,
                        time: Double = 0) -> Platform? {
        var best: Platform?
        var firstContact = Double.infinity
        for shelf in platforms where shelf.isSolid(at: time) {
            let before = shelf.origin(at: max(0, time - Tuning.step))
            let after = shelf.origin(at: time)
            let startGap = a.y - before.y, endGap = b.y - after.y
            guard startGap >= -0.00001, endGap <= 0.00001, endGap <= startGap else { continue }
            let fraction = max(0, min(1, startGap / max(0.000001, startGap - endGap)))
            let startX = a.x - before.x, endX = b.x - after.x
            let crossing = startX + (endX - startX) * fraction
            if fraction < firstContact && min(crossing, endX) + halfWidth > 0
                && max(crossing, endX) - halfWidth < shelf.width {
                best = shelf
                firstContact = fraction
            }
        }
        return best
    }

    mutating func step(axis: Double, held: Bool, platforms: [Platform], bonusJumps: Int,
                       time: Double = 0) -> Motion {
        let dt = Tuning.step
        let old = position
        if grounded, let support = platforms.first(where: {
            $0.motion != nil && $0.supports(old, halfWidth: Tuning.halfWidth, at: max(0, time - dt))
        }), support.isSolid(at: time) {
            position = old + (support.origin(at: time) - support.origin(at: max(0, time - dt)))
        }
        let wasGrounded = grounded
        var jumped = false
        coyote = grounded ? Tuning.coyote : max(0, coyote - dt)
        if grounded { airJumps = bonusJumps }
        if buffered > 0, coyote > 0 || airJumps > 0 {
            if coyote <= 0 { airJumps -= 1 }
            velocity.y = Tuning.jumpSpeed; coyote = 0; buffered = 0; grounded = false; jumped = true; jumpCanCut = true
        }
        buffered = max(0, buffered - dt)
        let target = max(-1, min(1, axis)) * Tuning.runSpeed
        if isRushing {
            velocity.x = facing * Tuning.rushSpeed
        } else {
            let acceleration = grounded ? (target == 0 ? Tuning.brake : Tuning.groundAccel) : Tuning.airAccel
            let turn = target * velocity.x < 0 ? 1.55 : 1.0
            let maximumChange = acceleration * turn * dt
            velocity.x += max(-maximumChange, min(maximumChange, target - velocity.x))
            if abs(axis) > 0.12 { facing = axis < 0 ? -1 : 1 }
        }
        if jumpCanCut && !held { velocity.y = min(velocity.y,Tuning.cutSpeed); jumpCanCut = false }
        if velocity.y <= 0 { jumpCanCut = false }
        velocity.y = max(-Tuning.fallCap, velocity.y - Tuning.gravity * dt)
        position = position + velocity * dt
        let ceiling = Tuning.height - Tuning.bodyHeight - 4
        if position.y > ceiling { position.y = ceiling; velocity.y = min(0,velocity.y) }
        position.x = max(Tuning.halfWidth, min(Tuning.width - Tuning.halfWidth, position.x))
        if position.x == Tuning.halfWidth && velocity.x < 0 || position.x == Tuning.width - Tuning.halfWidth && velocity.x > 0 {
            velocity.x = 0
        }
        grounded = false
        if let floor = Self.landing(from: old, to: position, platforms: platforms, halfWidth: Tuning.halfWidth, time: time) {
            let impact = -velocity.y
            position.y = floor.origin(at: time).y; velocity.y = 0; grounded = true
            if !wasGrounded { return .landed(impact) }
        }
        return jumped ? .jumped : .none
    }
}
