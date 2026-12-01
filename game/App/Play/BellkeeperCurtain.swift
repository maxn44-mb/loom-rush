import SpriteKit
import RushCore

/// All coordinates here are world-sized around the last strike. The parent
/// supplies the live projection, including after resizing or loading a save.
@MainActor
final class BellkeeperCurtain: SKNode {
    private let art = RoomSprites.shared
    private let body = SKSpriteNode()
    private let bell = SKNode()
    private let halo = SKSpriteNode()
    private let peals = [SKShapeNode(), SKShapeNode()]
    private var motes: [SKSpriteNode] = []

    override init() {
        super.init()
        zPosition = 14
        halo.texture = art.glow
        halo.color = UIColor(rrHex: 0xffc878)
        halo.colorBlendFactor = 0.90
        halo.zPosition = -2
        addChild(halo)
        for peal in peals {
            let p = CGMutablePath()
            p.addArc(center: .zero, radius: 22, startAngle: 0.23, endAngle: 2.76, clockwise: false)
            p.move(to: CGPoint(x: -21, y: -6.6))
            p.addArc(center: .zero, radius: 22, startAngle: 3.45, endAngle: 5.93, clockwise: false)
            peal.path = p
            peal.strokeColor = UIColor(rrHex: 0xffdfa1)
            peal.lineCap = .round
            peal.lineWidth = 0.8
            peal.zPosition = -1
            addChild(peal)
        }
        body.size = CGSize(width: 51 * 1.02, height: 48 * 1.02)
        addChild(body)

        // The missing shift bell has a cast flared lip, dark clapper and
        // a willow cord. Its silhouette remains legible on the cover screen.
        let bronze = CGMutablePath()
        bronze.move(to: CGPoint(x: -8, y: -2.5))
        bronze.addQuadCurve(to: CGPoint(x: -4, y: 4), control: CGPoint(x: -4.9, y: -0.2))
        bronze.addQuadCurve(to: CGPoint(x: 4.2, y: 4), control: CGPoint(x: 0.2, y: 10.6))
        bronze.addQuadCurve(to: CGPoint(x: 8, y: -2.5), control: CGPoint(x: 5.2, y: -0.5))
        bronze.addQuadCurve(to: CGPoint(x: -8, y: -2.5), control: CGPoint(x: 0, y: -5.4))
        bronze.closeSubpath()
        let casting = SKShapeNode(path: bronze)
        casting.fillColor = UIColor(rrHex: 0xe8ab62)
        casting.strokeColor = UIColor(rrHex: 0x382d3b)
        casting.lineWidth = 1.25
        let lip = SKShapeNode(ellipseOf: CGSize(width: 14, height: 2.8))
        lip.position.y = -2.9
        lip.fillColor = UIColor(rrHex: 0x724750)
        lip.strokeColor = UIColor(rrHex: 0xf2ce89)
        lip.lineWidth = 0.7
        let tongue = SKShapeNode(circleOfRadius: 1.65)
        tongue.position.y = -4.5
        tongue.fillColor = UIColor(rrHex: 0xffe6a6)
        tongue.strokeColor = casting.strokeColor
        tongue.lineWidth = 0.7
        let handle = SKShapeNode(ellipseOf: CGSize(width: 3.7, height: 4.1))
        handle.position.y = 7
        handle.strokeColor = UIColor(rrHex: 0xa6dcca)
        handle.lineWidth = 1.45
        bell.addChild(handle)
        bell.addChild(casting)
        bell.addChild(lip)
        bell.addChild(tongue)
        bell.zPosition = 2
        addChild(bell)
        for index in 0..<7 {
            let light = SKSpriteNode(texture: art.image("guide_wisp"))
            light.size = CGSize(width: index.isMultiple(of: 3) ? 5.5 : 3.8, height: index.isMultiple(of: 3) ? 4 : 2.8)
            light.zPosition = 1
            addChild(light)
            motes.append(light)
        }
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    // Encounter authority advances on the core's clock. SpriteKit actions would
    // otherwise restart the pose and detached prop on a cold restore.
    func render(entrance: Double?, farewell: BellFarewell?, chapter: JourneyWorld, point: CGPoint, unit: CGFloat,
                reducedMotion: Bool, reducedFlashes: Bool) {
        position = point
        setScale(unit)
        let departing = farewell != nil
        let elapsed = departing ? GameWorld.bellFarewellDuration - (farewell?.remaining ?? 0)
                               : GameWorld.bellEntranceDuration - (entrance ?? 0)
        let cast = departing ? fraction(elapsed, 0.29, 0.98) : fraction(elapsed, 0.30, 1.12)
        let settle = departing ? fraction(elapsed, 1.27, 1.95) : fraction(elapsed, 1.82, 2.60)
        let glow = reducedFlashes ? 0.14 : 0.34
        halo.size = CGSize(width: departing ? 81 : 76, height: departing ? 69 : 76)
        halo.alpha = glow * (0.22 + 0.78 * cast) * (1 - settle)
        body.isHidden = !departing
        bell.isHidden = !departing
        if departing {
            let cell = elapsed < 0.19 ? 7 : elapsed < 0.53 ? 13 : elapsed < 0.91 ? 14 : 15
            let sheet = JourneyCast.sheet(for: .bellkeeper, in: chapter, cel: art.isCel)
            let count = JourneyCast.frameCount(for: .bellkeeper, in: chapter, cel: art.isCel)
            let drawing = count == 6 ? (elapsed < 0.55 ? 4 : 5) : cell
            body.texture = art.frame(sheet, drawing, count: count)
            body.xScale = chapter == .works ? 1 : CGFloat(farewell?.facing ?? 1)
            let bow = reducedMotion ? 0 : cast
            body.position.y = -6 * bow
            body.zRotation = -0.19 * bow
            body.alpha = 1 - fraction(elapsed, 0.65, 1.34)
            let release = reducedMotion ? 1 : fraction(elapsed, 0.34, 1.26)
            bell.position = CGPoint(x: reducedMotion ? 0 : 8 * sin(release * .pi), y: 1 + 13 * release)
            bell.zRotation = reducedMotion ? 0 : sin(release * 1.8 * .pi) * (1 - release) * 0.39
            bell.alpha = fraction(elapsed, 0.31, 0.65) * (1 - settle)
        }
        for (index, peal) in peals.enumerated() {
            let start = (departing ? 0.42 : 0.76) + Double(index) * 0.34
            let arc = fraction(elapsed, start, start + (departing ? 0.83 : 1.07))
            peal.isHidden = reducedMotion || arc <= 0 || arc >= 1
            if !peal.isHidden {
                peal.setScale(0.66 + arc * 0.93)
                peal.alpha = sin(.pi * arc) * (reducedFlashes ? 0.16 : 0.55)
            }
        }
        for (index, mote) in motes.enumerated() {
            mote.isHidden = !departing || (reducedMotion && index > 1)
            if mote.isHidden { continue }
            let u = fraction(elapsed, 0.50 + Double(index) * 0.057, 1.79 + Double(index) * 0.022)
            let spread = reducedMotion ? 0 : u
            let theta = Double(index) * 2.39996
            mote.position = CGPoint(x: cos(theta) * (4 + 25 * spread),
                                    y: 6 + sin(theta) * (3 + 12 * spread) + 17 * spread)
            mote.alpha = sin(.pi * u) * (reducedFlashes ? 0.45 : 0.9)
        }
    }

    private func fraction(_ time: Double, _ start: Double, _ end: Double) -> Double {
        let t = min(1, max(0, (time - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }
}
