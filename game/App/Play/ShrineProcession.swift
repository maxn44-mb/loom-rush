import SpriteKit
import RushCore

/// The visible receiver for each circuit of the window. The same three niches
/// receive deeper colours in later circuits, in their original reading order.
@MainActor
final class ShrineProcession: SKNode {
    private let schedule: ShrineHomecoming
    private let totalRings: Int
    private let still: Bool
    private let art = RoomSprites.shared
    private var shrines: [SKSpriteNode] = []
    private var halos: [SKSpriteNode] = []
    private let spark = SKNode()
    private var wake: [SKSpriteNode] = []
    private(set) var creditedRings = -1
    private(set) var travelingTo = -1
    private(set) var progressPermille = 0
    private let hues: [UInt32] = [0xffcf7e, 0xa5ecd5, 0xf8b09d, 0xc1cfff]

    init(schedule: ShrineHomecoming, rings: Int, still: Bool, gallery: CGRect) {
        self.schedule = schedule
        totalRings = rings
        self.still = still
        super.init()
        let height = min(32, gallery.height * 0.40)
        // The painted bays in each edition have different pier spacing. The
        // lower two steps sit on the dry side of the coping, above its front lip.
        let centers: [CGFloat] = art.isCel ? [0.160, 0.500, 0.834] : [0.235, 0.500, 0.765]
        let base = gallery.maxY - gallery.height * 0.722
        for fraction in centers {
            let foot = CGPoint(x: gallery.minX + gallery.width * fraction, y: base)
            let contact = SKSpriteNode(texture: art.image("prop_shadow"))
            contact.position = foot
            contact.size = CGSize(width: height * 0.78, height: height * 0.14)
            contact.zPosition = -1.25
            contact.alpha = 0.69
            addChild(contact)
            let shrine = SKSpriteNode(texture: art.image("shrine_unlit"))
            shrine.anchorPoint = CGPoint(x: 0.5, y: 0)
            shrine.size = CGSize(width: height * 0.80, height: height)
            shrine.position = foot
            shrine.zPosition = -1.2
            addChild(shrine)
            shrines.append(shrine)
            let halo = softLight(size: height * 1.55)
            halo.position = CGPoint(x: shrine.position.x, y: base + height * 0.40)
            halo.zPosition = -1.3
            addChild(halo)
            halos.append(halo)
        }
        guard !still, !schedule.transfers.isEmpty else { return }
        let aura = softLight(size: 19)
        aura.alpha = 0.78
        spark.addChild(aura)
        let flame = SKSpriteNode(texture: art.frame("prop_spark", 0))
        flame.size = CGSize(width: 8, height: 8)
        spark.addChild(flame)
        spark.zPosition = 15
        spark.isHidden = true
        addChild(spark)
        for index in 0..<5 {
            let bead = softLight(size: CGFloat(8 - index))
            bead.zPosition = 14
            bead.isHidden = true
            addChild(bead)
            wake.append(bead)
        }
    }

    required init?(coder: NSCoder) { fatalError("Use the shrine initializer") }

    private func softLight(size: CGFloat) -> SKSpriteNode {
        let node = SKSpriteNode(texture: art.glow)
        node.size = CGSize(width: size, height: size)
        node.blendMode = .add
        node.color = UIColor(rrHex: hues[0])
        node.colorBlendFactor = 1
        return node
    }

    func draw(at time: Double, from rose: FireflyWindowScenery) {
        let entries = schedule.transfers
        if creditedRings == totalRings, travelingTo == -1 { return }
        let arrived = still ? totalRings : entries.last(where: { time >= $0.end })?.ring ?? schedule.ringsAtStart
        if creditedRings != arrived {
            if creditedRings >= 0, arrived > creditedRings, !still {
                RushAudio.shared.play(.windowCall)
                if UIAccessibility.isVoiceOverRunning {
                    UIAccessibility.post(notification: .announcement,
                                         argument: "Light reached shrine \((arrived - 1) % 3 + 1) beneath the hall.")
                }
            }
            creditedRings = arrived
            for (index, shrine) in shrines.enumerated() {
                let offerings = arrived / 3 + (index < arrived % 3 ? 1 : 0)
                shrine.texture = art.image(offerings > 0 ? "shrine_lit" : "shrine_unlit")
                halos[index].alpha = offerings > 0 ? 0.42 : 0
                let tint = UIColor(rrHex: hues[max(0, offerings - 1) % hues.count])
                halos[index].color = tint
                shrine.color = tint
                shrine.colorBlendFactor = offerings > 1 ? 0.20 : 0
            }
        }
        guard !still, let flight = entries.first(where: { time >= $0.start && time < $0.end }) else {
            if travelingTo >= 0 {
                spark.isHidden = true
                for bead in wake { bead.isHidden = true }
            }
            travelingTo = -1
            progressPermille = 0
            return
        }
        travelingTo = flight.shrine
        let progress = (time - flight.start) / (flight.end - flight.start)
        progressPermille = Int(progress * 1_000)
        let window = rose.convert(rose.center, to: self)
        let end = halos[flight.shrine].position
        func point(_ fraction: Double) -> CGPoint {
            let t = max(0, min(1, fraction))
            let smooth = t * t * (3 - 2 * t)
            let arch = sin(.pi * t)
            return CGPoint(x: window.x + (end.x - window.x) * smooth,
                           y: window.y + (end.y - window.y) * smooth + 16 * arch)
        }
        spark.isHidden = false
        spark.position = point(progress)
        spark.setScale(0.78 + 0.32 * sin(.pi * progress))
        for (index, bead) in wake.enumerated() {
            let lag = Double(index + 1) * 0.026
            bead.isHidden = progress <= lag
            bead.position = point(progress - lag)
            bead.alpha = CGFloat(5 - index) * 0.095 * min(1, (1 - progress) * 12)
        }
    }
}
