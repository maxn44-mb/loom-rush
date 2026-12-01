import SpriteKit
import RushCore

/// Across the tarn, through the last lit window, and down to the playable floor.
/// Every layer samples the same clock, so seeking, folding and pausing are continuous.
@MainActor
final class CastleOpening: SKNode {
    private let exterior = SKNode()
    private var planes: SceneryDepth!
    var visibleDepth: SceneryDepth? { exterior.isHidden ? nil : planes }

    private let wide = SKNode(), watergate = SKNode()
    private let art = RoomSprites.shared
    private let valley = SKSpriteNode(), island = SKSpriteNode()
    private let moon = SKSpriteNode(), moonHalo = SKSpriteNode(), window = SKSpriteNode()
    private let willow = SKSpriteNode(), shore = SKSpriteNode()
    private let gateWall = SKSpriteNode(), gallery = SKSpriteNode()
    private let guide = SKNode(), lantern = SKSpriteNode(), moth = SKSpriteNode()
    private let wingSilk = SKSpriteNode(), neckSilk = SKSpriteNode()
    private let wordmark = SKSpriteNode()
    private var previousSoundTime: TimeInterval?
    private let sounds: [(time: TimeInterval, cue: RushCue)] = [
        (2.15, .tarnDrop), (7.5, .tarnDrop), (15.1, .windowCall), (21.8, .windowCall)
    ]
    private var fireflies: [SKSpriteNode] = []
    private var ripples: [SKSpriteNode] = []

    override init() {
        super.init()
        addChild(exterior)
        exterior.addChild(wide)
        exterior.addChild(watergate)
        watergate.zPosition = 11
        planes = SceneryDepth(.arrival, viewport: .zero, parent: wide)
        texture(valley, "castle_tarn", planes.group(.distance), 0)
        texture(moonHalo, "prop_halo", planes.group(.sky), 1)
        glow(moonHalo, 0xaacfc9)
        texture(moon, "arrival_moon", planes.group(.sky), 2)
        texture(island, "castle_island", planes.group(.structure), 4)
        // The amber door, including its sill, is painted into this one specific sprite.
        island.anchorPoint = art.isCel ? CGPoint(x: 0.500, y: 0.175) : CGPoint(x: 0.482, y: 0.195)
        texture(window, "prop_halo", planes.group(.structure), 5)
        glow(window, 0xffc47a)
        texture(willow, "arrival_willow", planes.group(.decoration), 8)
        willow.anchorPoint = CGPoint(x: 0, y: 1)
        texture(shore, art.isCel ? "arrival_waterlily" : "arrival_reeds", planes.group(.decoration), 9)
        if art.isCel {
            texture(gallery, "arrival_gallery", watergate, 0)
            texture(gateWall, "arrival_watergate", watergate, 1)
            // Both pivots mark the same window in the 768 × 512 registration study.
            gateWall.anchorPoint = CGPoint(x: 566.0/768, y: 1 - 255.0/512)
            gallery.anchorPoint = CGPoint(x: 144.0/186, y: 108.0/269)
        } else {
            texture(gallery, "castle_crypt", watergate, 0)
            texture(gateWall, "castle_threshold", watergate, 1)
        }

        for _ in 0..<8 {
            let fly = SKSpriteNode()
            texture(fly, "prop_dust", planes.group(.atmosphere), 10)
            glow(fly, 0xd6e3aa)
            fireflies.append(fly)
        }
        for _ in 0..<8 {
            let line = SKSpriteNode(color: UIColor(rrHex: 0xa3c8c0), size: .zero)
            line.zPosition = 3
            planes.group(.distance).addChild(line)
            ripples.append(line)
        }
        let guideHalo = SKSpriteNode()
        texture(guideHalo, "prop_halo", guide, 0)
        glow(guideHalo, 0xffd48b)
        guideHalo.size = CGSize(width: 16, height: 16)
        let ember = SKSpriteNode(color: UIColor(rrHex: 0xffe2a2), size: CGSize(width: 2, height: 2))
        guide.addChild(ember)
        guide.zPosition = 13
        addChild(guide)
        texture(lantern, "prop_halo", self, 14)
        glow(lantern, 0xffc283)
        moth.zPosition = 15
        moth.anchorPoint = CGPoint(x: 0.5, y: 0.035)
        addChild(moth)
        for layer in [wingSilk, neckSilk] {
            layer.anchorPoint = moth.anchorPoint
            layer.zPosition = layer === wingSilk ? 0.01 : 0.02
            moth.addChild(layer)
        }
        texture(wordmark, "loom_wordmark", self, 16)
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    private func texture(_ node: SKSpriteNode, _ name: String, _ parent: SKNode, _ depth: CGFloat) {
        node.texture = art.image(name)
        node.zPosition = depth
        parent.addChild(node)
    }

    private func glow(_ node: SKSpriteNode, _ tint: UInt32) {
        node.color = UIColor(rrHex: tint)
        node.colorBlendFactor = 0.85
        node.blendMode = .add
    }

    /// Smoothly join holds at both ends of a camera move.
    private func ease(_ t: Double, _ start: Double, _ end: Double) -> CGFloat {
        let f = min(1, max(0, (t-start)/(end-start)))
        return CGFloat(f*f*(3-2*f))
    }

    private func mix(_ a: CGFloat, _ b: CGFloat, _ f: CGFloat) -> CGFloat { a + (b-a)*f }
    private func blend(_ a: CGPoint, _ b: CGPoint, _ f: CGFloat) -> CGPoint {
        CGPoint(x: mix(a.x, b.x, f), y: mix(a.y, b.y, f))
    }

    func render(sceneTime t: Double, elapsed: Double, viewport size: CGSize, landing: CGPoint, unit: CGFloat,
                character: Pilot, dress: LoomDress, reducedMotion: Bool, reducedFlashes: Bool) {
        guard size.width > 0, size.height > 0 else { return }
        if let previousSoundTime, t > previousSoundTime, t - previousSoundTime < 0.5 {
            for sound in sounds where sound.time > previousSoundTime && sound.time <= t {
                RushAudio.shared.play(sound.cue)
            }
        }
        previousSoundTime = t
        let w = size.width, h = size.height, short = min(w, h)
        planes.resize(to: size)
        planes.apply(movement: .zero)
        let moving = !reducedMotion
        let pan = ease(t, 3, 20)
        let sail = ease(t, 11.5, 21)
        let arrive = reducedMotion ? ease(t, 18.2, 20.5) : ease(t, 18.8, 20.0)
        let across = ease(t, 18.2, 26.3)
        let through = ease(t, 24.2, 26.6)
        let motion = moving ? across : 0.5
        let farGate = CGPoint(x: w * mix(0.89, 0.67, moving ? pan : 0.8), y: h * 0.33)
        let nearGate = CGPoint(x: w * mix(0.73, 0.63, motion), y: h * mix(0.48, 0.50, motion))
        let gate = blend(farGate, nearGate, arrive)
        wide.isHidden = arrive >= 1
        watergate.isHidden = arrive <= 0 || through >= 1
        watergate.alpha = arrive
        exterior.isHidden = through >= 1
        exterior.alpha = 1 - through
        if !wide.isHidden {
            // The lake moves slowly. The passing branch and rooted waterlilies
            // travel on their own planes, never enlarging with the castle.
            let drift = moving ? pan : 0.65
            let horizon = h * 0.295
            let height = max((h-horizon+planes.travel.height+1)/0.726,
                             (horizon+planes.travel.height+1)/0.274)
            let field = max(w*1.22, height*3)
            valley.size = CGSize(width: field, height: field/3)
            valley.position = CGPoint(x: w*0.5 + (0.5-drift)*min(w*0.12, (field-w)/2),
                                      y: horizon + valley.size.height*0.226)
            moon.position = CGPoint(x: w*mix(0.205, 0.135, drift), y: h*0.83)
            moon.size = CGSize(width: short*0.105, height: short*0.105)
            moonHalo.position = moon.position
            moonHalo.size = CGSize(width: short*0.17, height: short*0.17)
            moonHalo.alpha = 0.105
            let width = min(w*0.77, h*0.79)*mix(0.93, 1.04, drift)
            island.position = farGate
            island.size = CGSize(width: width, height: width*0.75)
            island.color = UIColor(rrHex: 0x254054)
            island.colorBlendFactor = mix(0.29, 0.16, drift)
            window.position = farGate
            window.size = CGSize(width: width*0.098, height: width*0.098)
            window.alpha = reducedFlashes ? 0.29 : 0.29 + 0.035*sin(elapsed*1.4)
            let branchWidth = min(w*0.55, h*0.65)
            willow.size = CGSize(width: branchWidth, height: branchWidth*148/226)
            willow.position = CGPoint(x: -branchWidth*mix(0.06, 0.72, drift), y: h+branchWidth*0.13)
            let lilyWidth = min(w*0.37, h*0.38)
            shore.size = CGSize(width: lilyWidth, height: lilyWidth*0.248)
            shore.position = CGPoint(x: w*mix(0.40, 0.13, moving ? sail : 0.6),
                                     y: h*0.125 + (moving ? 0.8*sin(elapsed*0.8) : 0))
            animateWater(t: elapsed, size: size, moving: moving, pan: drift)
            animateFireflies(t: elapsed, sceneTime: t, size: size, moving: moving, twinkle: !reducedFlashes, pan: drift)
        }
        if !watergate.isHidden {
            if art.isCel {
                // Move the jamb past the eye while the inner ribs and window
                // turn more slowly. Overscan covers both portrait and landscape.
                let width = max(w*1.45, h*1.60) * mix(1, 1.035, motion)
                gateWall.size = CGSize(width: width, height: width/1.5)
                gateWall.position = nearGate
                gallery.size = CGSize(width: width*186/768*1.12, height: width*269/768*1.12)
                gallery.position = CGPoint(x: nearGate.x + (motion-0.5)*width*0.013,
                                           y: nearGate.y - (motion-0.5)*width*0.006)
            } else {
                let wallWidth = max(w*1.50, h*3.05)
                gallery.size = CGSize(width: wallWidth, height: wallWidth/3)
                // Centre the portal in the middle arcade. Its lowest step
                // sits on the coping at row 185 of the 200-pixel crypt.
                let coping = h*0.07
                gallery.position = CGPoint(x: nearGate.x, y: coping+gallery.size.height*(185.0/200 - 0.5))
                gateWall.size = CGSize(width: h*0.49, height: h*0.70)
                gateWall.position = CGPoint(x: nearGate.x, y: coping+gateWall.size.height*0.49)
            }
        }

        let summon = ease(t, 3.8, 10.5)
        let heading = ease(t, 11.8, 20.1)
        let approach = ease(t, 19.6, 24.85)
        let wingLift = moving ? sin(elapsed*1.8)*short*0.008 : 0
        let lakeFlight = CGPoint(x: w*(mix(-0.10, 0.22, summon) + 0.23*heading),
                                 y: h*(0.425 + 0.065*heading) + wingLift)
        // Match the direction of travel on either side of the doorway. Loom
        // slips into the recess, then glides to the sill from the near aisle.
        let inside = t >= 24.85
        let alight = ease(t, 24.85, 27.28)
        let gliding = CGPoint(x: max(short*0.02, landing.x-short*0.16), y: landing.y+short*0.17)
        let feet = inside ? blend(gliding, landing, alight) : blend(lakeFlight, nearGate, approach)
        let scale = inside ? mix(26.4*unit*0.82, 26.4*unit, alight) : mix(short*0.125, short*0.065, approach)
        moth.size = CGSize(width: scale, height: scale*27.2/26.4)
        moth.position = feet
        let airborne = t < 27.17
        let beat = Int(elapsed * (approach > 0.7 ? 4.4 : 5.8)) % 4
        let frame = airborne ? (beat < 2 ? 5 : 6) : (t < 27.29 ? 7 : 0)
        let exposure: MothExposure?
        if !art.isCel { exposure = nil }
        else if t > 27.17 { exposure = MothExposure(t < 27.29 ? .flight : .acting, t < 27.29 ? 6 : 0) }
        else if t > 26.5 { exposure = MothExposure(.flight, 4) }
        else if t > 24.8 { exposure = MothExposure(.evening, 7) }
        else { exposure = .flight(at: elapsed, still: reducedMotion) }
        moth.texture = exposure?.texture(for: character.rawValue) ?? art.frame("pilot_" + character.rawValue, frame, count: 8)
        for (layer, item) in [(wingSilk, dress[.wings]), (neckSilk, dress[.scarf])] {
            layer.isHidden = item == nil
            if let item {
                layer.texture = exposure?.texture(for: item.rawValue) ?? art.frame("wear_" + item.rawValue, frame, count: 8)
                layer.size = moth.size
            }
        }
        moth.zRotation = moving && airborne ? (0.045*sin(elapsed*1.8) - 0.10*approach) * (1-alight) : 0
        moth.alpha = t >= 27.3 ? 0 : (inside ? ease(t, 24.85, 25.7) : 1-ease(t, 24.0, 24.85))
        lantern.size = CGSize(width: scale*1.25, height: scale*1.25)
        lantern.position = CGPoint(x: feet.x + scale*0.18, y: feet.y + scale*0.31)
        lantern.alpha = (0.19 + (reducedFlashes ? 0 : 0.035*sin(elapsed*3))) * moth.alpha

        let guidePos = CGPoint(x: feet.x + short*(0.10 + 0.03*sin(elapsed*1.1)),
                               y: feet.y + short*(0.13 + (moving ? 0.04*sin(elapsed*1.5) : 0)))
        guide.position = blend(guidePos, gate, ease(t, 13, 19.5))
        guide.setScale(short/330)
        guide.alpha = ease(t, 3.9, 5.2) * (1-ease(t, 18, 20))
        let titleWidth = min(w*0.57, h*0.60)
        wordmark.size = CGSize(width: titleWidth, height: titleWidth*0.5)
        wordmark.position = CGPoint(x: w*(w > h ? 0.37 : 0.49), y: h*0.80)
        wordmark.alpha = ease(t, 12.15, 16.6) * (1-ease(t, 18.5, 21.6))
    }

    private func animateFireflies(t: Double, sceneTime: Double, size: CGSize, moving: Bool, twinkle: Bool, pan: CGFloat) {
        let short = min(size.width, size.height)
        for (i, fly) in fireflies.enumerated() {
            let seed = Double(i)*2.39996
            let offset = moving ? t*0.005 - pan*0.23 + sin(t*0.40+seed)*0.009 : 0
            let x = (Double(i)*0.38197 + offset + 1).truncatingRemainder(dividingBy: 1)
            let y = 0.18 + (0.50+0.50*sin(seed*3.7))*0.35 + (moving ? 0.018*cos(t*0.57+seed) : 0)
            fly.position = CGPoint(x: x*size.width, y: y*size.height)
            let radius = short * (i%4 == 0 ? 0.009 : 0.006)
            fly.size = CGSize(width: radius, height: radius)
            fly.alpha = (twinkle ? 0.31+0.28*sin(seed+t*0.8) : 0.31) * (1-ease(sceneTime, 20, 22))
        }
    }

    private func animateWater(t: Double, size: CGSize, moving: Bool, pan: CGFloat) {
        for (i, line) in ripples.enumerated() {
            let seed = Double(i)*1.618
            let position = (Double(i)*0.331 + 0.03 + (moving ? 0.006*sin(t*0.53+seed) : 0) + 1-pan*0.04)
                .truncatingRemainder(dividingBy: 1)
            line.position = CGPoint(x: position*size.width,
                                    y: size.height*(0.10 + (0.5+0.5*sin(seed*17))*0.142))
            line.size = CGSize(width: size.width*(0.010+0.012*(1+cos(seed))), height: max(0.6,size.height*0.0014))
            line.alpha = moving ? 0.12+0.09*sin(t*0.8+seed) : 0.13
        }
    }
}
