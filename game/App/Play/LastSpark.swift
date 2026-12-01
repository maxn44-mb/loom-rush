import SpriteKit

/// A little constellation grows from the lamp. Each seed has its own launch
/// time, folded wing and curved flight, all measured in the room's own pixels.
@MainActor
final class LastSpark: SKNode {
    static let duration: TimeInterval = 3
    private(set) var elapsed: TimeInterval = 0
    private let twilight = SKSpriteNode(color: UIColor(rrHex: 0x08171f), size: .zero)
    private let lamp = SKSpriteNode(texture: RoomSprites.shared.glow)
    private let wick = SKSpriteNode(texture: RoomSprites.shared.image("farewell_wick"))
    private let blackout = SKSpriteNode(color: .black, size: .zero)
    private var seeds: [SKSpriteNode] = []

    override init() {
        super.init()
        twilight.zPosition = 29
        addChild(twilight)
        lamp.blendMode = .add
        lamp.zPosition = 36
        wick.zPosition = 37
        addChild(lamp)
        addChild(wick)
        blackout.zPosition = 40
        addChild(blackout)
        for i in 0..<22 {
            let seed = SKSpriteNode(texture: RoomSprites.shared.image("farewell_seed"))
            seed.zPosition = 35 + CGFloat(i) * 0.01
            addChild(seed)
            seeds.append(seed)
        }
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    func advance(by seconds: TimeInterval) {
        elapsed = min(Self.duration, elapsed + seconds)
    }

    func fraction(from start: Double, to end: Double) -> CGFloat {
        let t = min(1, max(0, (elapsed - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }

    func draw(at origin: CGPoint, viewport: CGSize, unit: CGFloat, still: Bool, gentleLight: Bool) {
        twilight.size = CGSize(width: viewport.width * 2, height: viewport.height * 2)
        twilight.position = CGPoint(x: viewport.width * 0.5, y: viewport.height * 0.5)
        twilight.alpha = 0.70 * fraction(from: 0.04, to: 1.85)
        blackout.size = twilight.size
        blackout.position = twilight.position
        blackout.alpha = fraction(from: 1.82, to: 2.94)
        let rise = fraction(from: 0.65, to: 2.36)
        let point = CGPoint(x: origin.x + (still ? 0 : sin(rise * .pi) * 3 * unit),
                            y: origin.y + (still ? 0 : 16 * unit * rise))
        wick.position = point
        wick.size = CGSize(width: 10 * unit, height: 15 * unit)
        wick.alpha = fraction(from: 0.63, to: 1.39)
        lamp.position = point
        let pulse = gentleLight ? 0 : sin(elapsed * 10.5) * (1 - rise)
        let radius = (43 + 5 * pulse - 6 * rise) * unit
        lamp.size = CGSize(width: radius, height: radius)
        lamp.alpha = 0.48 + 0.10 * pulse
        for (i, seed) in seeds.enumerated() {
            let launch = 0.37 + Double(i % 7) * 0.115
            let flight = min(1, max(0, (elapsed - launch) / (1.35 + Double(i % 4) * 0.16)))
            let angle = Double(i) * 2.39996
            let span = (17 + Double(i % 5) * 5) * unit
            seed.position = CGPoint(x: origin.x + (cos(angle) * span * flight + sin(flight * .pi) * sin(angle) * 4 * unit),
                                    y: origin.y + (10 + Double(i % 6) * 5) * unit * flight + sin(flight * .pi) * 5 * unit)
            let length = (i.isMultiple(of: 3) ? 6.0 : 3.4) * unit
            seed.size = CGSize(width: length, height: length)
            seed.zRotation = angle + flight * 0.42
            seed.alpha = still ? 0 : sin(.pi * flight) * 0.86
        }
    }
}
