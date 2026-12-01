import Foundation

/// All phases use the room's fixed-step clock, which also survives a checkpoint.
public enum PlatformMotion: String, Codable, Sendable {
    case lift, traverse, orbit, shutter

    init?(chapter: JourneyWorld) {
        switch chapter {
        case .works: return nil
        case .royal: self = .lift
        case .rooftops: self = .traverse
        case .clouds: self = .orbit
        case .dungeons: self = .shutter
        }
    }
}

extension Platform {
    public func origin(at time: Double) -> Vec2 {
        let rest = Vec2(x, y)
        guard let motion else { return rest }
        // The lateral excursion always points into the room from the masonry.
        let inward = x + width / 2 < Tuning.width / 2 ? 1.0 : -1.0
        switch motion {
        case .lift: return rest + Vec2(0, 13 * sin(time * 1.35))
        case .traverse: return rest + Vec2(inward * 17 * (1 - cos(time * 1.25)), 0)
        case .orbit: return rest + Vec2(inward * 12 * (1 - cos(time * 1.4)), 12 * sin(time * 1.4))
        case .shutter: return rest
        }
    }

    /// Four lamps burn down while the shutter is solid, then relight as it returns.
    public func shutterState(at time: Double) -> (solid: Bool, lamps: Int) {
        let phase = max(0, time).truncatingRemainder(dividingBy: 5)
        if phase < 3.25 {
            return (true, 4 - Int(phase * 4 / 3.25))
        }
        return (false, Int((phase - 3.25) * 4 / 1.75))
    }

    public func isSolid(at time: Double) -> Bool {
        motion != .shutter || shutterState(at: time).solid
    }

    func supports(_ feet: Vec2, halfWidth: Double, at time: Double) -> Bool {
        let lip = origin(at: time)
        return abs(lip.y - feet.y) < 0.00001 && feet.x + halfWidth > lip.x
            && feet.x - halfWidth < lip.x + width && isSolid(at: time)
    }
}
