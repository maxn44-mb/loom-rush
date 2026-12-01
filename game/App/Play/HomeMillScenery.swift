import SpriteKit
import RushCore

/// The distant masonry uses an aspect-fill projection above the actual floor.
/// Walkable ledges, leaves, furniture and threshold lights have world coordinates.
@MainActor
final class HomeMillScenery: SKNode {
    private let art = RoomSprites.shared
    private var architecture = SKSpriteNode()
    private let paintedLayers = SKNode()
    private(set) var planes: SceneryDepth!
    private var backCenter = CGPoint.zero
    private var thresholdHalo: SKSpriteNode?
    private var sanctuaryHalo: SKSpriteNode?
    private var readingHalo: SKSpriteNode?
    private var guide: SKSpriteNode?
    private var fireflies: [SKSpriteNode] = []
    private var stars: [SKSpriteNode] = []
    private let earnedFireflies: FireflyWindow
    private var rose: FireflyWindowScenery?
    private var procession: ShrineProcession?
    private var previousLights = -1
    var windowCenterInScene: CGPoint? {
        guard let rose, let scene else { return nil }
        let neutral = rose.convert(rose.center, to: planes.group(.structure))
        return paintedLayers.convert(neutral, to: scene)
    }
    #if DEBUG
    var fireflyReport: [String: Int] {
        var report = rose?.inspection ?? [:]
        report["glassChimes"] = RushAudio.shared.glassLandings
        report["shrinesCredited"] = procession?.creditedRings ?? 0
        report["shrineTarget"] = procession?.travelingTo ?? -1
        report["shrineFlightPermille"] = procession?.progressPermille ?? 0
        return report
    }
    #endif
    private var visitors: [SKSpriteNode] = []
    private var swingingCrown: SKSpriteNode?
    private var hangingVines: [SKSpriteNode] = []
    private let furnishing: AtelierItem?
    private var highlightHalo: SKSpriteNode?
    private var markerLights: [(node: SKSpriteNode, x: CGFloat)] = []
    private let still: Bool
    private let area: CastleArea
    private let chapter: JourneyWorld
    private let restoration: CastleRestoration
    private let highlight: CastleMilestone?
    private let floor = CGFloat(HomeMill.floor)
    private let floorDepth: CGFloat
    private let hallHeight: CGFloat
    private let localWidth: CGFloat
    private let side: CGFloat

    init(viewport: CGSize, origin: CGPoint, unit: CGFloat, presentation: CastlePresentation,
         reducedMotion: Bool, reducedFlashes: Bool, depth: LivingDepthIntensity) {
        still = reducedMotion || reducedFlashes
        area = presentation.area
        chapter = presentation.area == .hall ? presentation.chapter : .works
        earnedFireflies = presentation.fireflies
        restoration = presentation.restoration
        highlight = presentation.highlight
        furnishing = presentation.furnishing
        localWidth = viewport.width / unit
        floorDepth = origin.y / unit + HomeMill.floor
        hallHeight = viewport.height / unit - floorDepth
        side = -origin.x / unit
        super.init()
        position = origin
        setScale(unit)
        addChild(paintedLayers)
        planes = SceneryDepth(area == .hall ? DepthComposition(landing: chapter) : .conservatory, viewport: viewport,
                              pointsPerUnit: unit, intensity: depth, parent: paintedLayers)
        buildArchitecture()
        if area == .hall { furnishHall() } else { furnishSanctuary() }
        if chapter == .works { growGallery() }
        for index in 0..<(area == .sanctuary ? 11 : 7) where !still {
            let diameter = index.isMultiple(of: 3) ? 2.3 : 1.3
            let fly = sprite("prop_dust", at: .zero, width: diameter, height: diameter, z: -0.4)
            fly.color = UIColor(rrHex: index.isMultiple(of: 3) ? 0xf4ce88 : 0xb2d8bc)
            fly.colorBlendFactor = 1
            fly.blendMode = .add
            fly.move(toParent: planes.group(.atmosphere))
            fireflies.append(fly)
        }
        render(time: 0, playerX: 48)
    }

    required init?(coder: NSCoder) { fatalError("Use the viewport initializer") }

    @discardableResult
    private func sprite(_ name: String, at point: CGPoint, width: CGFloat, height: CGFloat,
                        z: CGFloat, anchor: CGPoint = CGPoint(x: 0.5, y: 0)) -> SKSpriteNode {
        let node = SKSpriteNode(texture: art.image(name))
        node.size = CGSize(width: width, height: height)
        node.anchorPoint = anchor
        node.position = point
        node.zPosition = z
        addChild(node)
        return node
    }

    @discardableResult
    private func object(_ name: String, x: CGFloat, y: CGFloat, scale: CGFloat = 1, z: CGFloat = -1.6) -> SKSpriteNode {
        let texture = art.image("castle_" + name)
        // Castle props are inked at three texels per world unit.
        let native = texture.size()
        let scale = art.isCel ? scale / 3 : scale
        return sprite("castle_" + name, at: CGPoint(x: x, y: y), width: native.width * scale,
                      height: native.height * scale, z: z)
    }

    private func glow(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, tint: UInt32, alpha: CGFloat) -> SKSpriteNode {
        let node = sprite("prop_halo", at: CGPoint(x: x, y: y), width: width, height: height, z: -0.6,
                          anchor: CGPoint(x: 0.5, y: 0.5))
        node.color = UIColor(rrHex: tint)
        node.colorBlendFactor = 1
        node.blendMode = .add
        node.alpha = alpha
        return node
    }

    private func buildNave() {
        // The opaque sky extends behind the sides of the sash and below its
        // sill. The fixed crypt covers the lower overscan at every tilt.
        let xMargin = planes.travel.width + 4
        let yMargin = planes.travel.height + 1
        let s = max((localWidth + 2*xMargin) / 640, (hallHeight + 2*yMargin) / 320)
        var bottom = floor - yMargin
        if area == .hall {
            // A short landscape aspect fill can carry the rose above the screen.
            // Crop the shared plates at the floor before losing the carved crown.
            let top = floor + hallHeight - yMargin
            bottom = min(bottom, top - FireflyWindowScenery.paintedCrownY * s)
        }
        backCenter = CGPoint(x: side + localWidth / 2, y: bottom)
        let corner = CGPoint(x: backCenter.x - 320*s, y: backCenter.y)
        architecture = DepthPlates.mount(area == .hall ? "nave" : "conservatory", on: planes, bottomLeft: corner,
                                          nativeHeight: 320, scale: s, z: -12)
        lightStone(architecture, underwater: false)
        if area == .hall {
            let door = CGPoint(x: (HomeMill.doorX - corner.x)/s, y: (floor + 55 - corner.y)/s)
            let glass = FireflyWindowScenery(window: earnedFireflies, start: door, still: still)
            glass.position = corner
            glass.setScale(s)
            planes.group(.structure).addChild(glass)
            rose = glass
        }
        if restoration.contains(.starWindow) {
            // These lights sit on the geometry of the rose or within the greenhouse glass.
            let frame = architecture.size
            let center = CGPoint(x: backCenter.x, y: backCenter.y + frame.height * 0.59)
            for i in 0..<8 {
                let angle = CGFloat(i) * .pi / 4
                let star = glow(x: center.x + cos(angle) * frame.width * 0.069,
                                y: center.y + sin(angle) * frame.width * 0.069,
                                width: 6, height: 6, tint: 0xffdf91, alpha: 0.74)
                star.zPosition = -10
                star.move(toParent: planes.group(.structure))
                stars.append(star)
            }
        }
    }

    private func buildChapterLanding() {
        let margin = CGSize(width: planes.travel.width + 2, height: planes.travel.height + 2)
        let s = max((localWidth + 2 * margin.width) / 416, (hallHeight + 2 * margin.height) / 300)
        let middle = side + localWidth / 2
        let corner = CGPoint(x: middle - 208 * s, y: floor + (hallHeight - 300 * s) / 2)
        DepthPlates.mount(chapter.rawValue, on: planes, bottomLeft: corner, nativeHeight: 300, scale: s, z: -12)

        let mount = planes.group(.structure)
        let width = min(localWidth * 0.47, hallHeight * (chapter == .royal ? 0.40 : 0.45))
        let scale = width / 112
        let inOpenAir = chapter == .rooftops || chapter == .clouds
        // Seat the royal window beneath the lancet. Leave the nearby roof vane
        // and the cloud lantern in clear silhouette beside the suspended windows.
        let center = CGPoint(x: middle - (inOpenAir ? min(localWidth, hallHeight) * 0.17 : 0),
                             y: floor + hallHeight * (chapter == .royal ? 0.46 : 0.69))
        let pin = center.y + 54 * scale
        let top = inOpenAir ? floor + hallHeight + margin.height : pin + 6 * scale
        let cord = SKSpriteNode(color: UIColor(rrHex: 0x74634e), size: CGSize(width: 1.1 * scale, height: top - pin))
        cord.position = CGPoint(x: center.x, y: pin)
        cord.anchorPoint = CGPoint(x: 0.5, y: 0)
        cord.zPosition = -11.1
        mount.addChild(cord)
        if !inOpenAir {
            let nail = SKShapeNode(ellipseOf: CGSize(width: 4.6 * scale, height: 3.1 * scale))
            nail.fillColor = UIColor(rrHex: 0xad895d)
            nail.strokeColor = UIColor(rrHex: 0x544249)
            nail.lineWidth = 0.7 * scale
            nail.position = CGPoint(x: center.x, y: top)
            nail.zPosition = cord.zPosition
            mount.addChild(nail)
        }

        let roseOrigin = CGPoint(x: center.x - 320 * scale, y: center.y - 189 * scale)
        let door = CGPoint(x: (HomeMill.doorX - roseOrigin.x) / scale, y: (floor + 55 - roseOrigin.y) / scale)
        let glass = FireflyWindowScenery(window: earnedFireflies, start: door, still: still, mountedChapter: chapter)
        glass.position = roseOrigin
        glass.setScale(scale)
        mount.addChild(glass)
        rose = glass
    }

    private func buildArchitecture() {
        if chapter == .works { buildNave() } else { buildChapterLanding() }
        let crypt = art.image("castle_crypt")
        let fullDepth = max(1, floorDepth)
        // A narrow viewport contains the entire three-bay arcade. The
        // reservoir can continue below it without stretching those arches.
        let naturalWidth = fullDepth * crypt.size().width / crypt.size().height
        let width = area == .hall ? min(naturalWidth, localWidth) : naturalWidth
        let height = width * crypt.size().height / crypt.size().width
        let middle = side + localWidth / 2
        let wings = max(0, Int(ceil((localWidth / width - 1) / 2)))
        for i in -wings...wings {
            let x = middle + CGFloat(i) * width
            let arch = sprite("castle_crypt", at: CGPoint(x: x, y: floor), width: width + 0.2,
                              height: height + 1, z: -3, anchor: CGPoint(x: 0.5, y: 1))
            lightStone(arch, underwater: true)
            if height + 1 < fullDepth {
                // Continue the painting from its waterline. Starting at the
                // same texel keeps the piers at their original proportions.
                let waterline: CGFloat = 0.19
                let top = (height + 1) * (1 - waterline)
                let source = CGRect(x: 0, y: 0, width: 1, height: waterline)
                let water = SKSpriteNode(texture: SKTexture(rect: source, in: crypt))
                water.size = CGSize(width: width + 0.2, height: fullDepth - top + 1)
                water.anchorPoint = CGPoint(x: 0.5, y: 1)
                water.position = CGPoint(x: x, y: floor - top)
                water.zPosition = -2.99
                addChild(water)
                lightStone(water, underwater: true)
            }
        }
        if let rose {
            let gallery = CGRect(x: middle - width / 2, y: floor - height, width: width, height: height)
            // A continuous causeway crosses the piers at their waterline.
            // Its front lip falls below the shrine soles, with reflections visible below.
            _ = sprite("shrine_causeway", at: CGPoint(x: middle, y: floor - height * 0.677),
                       width: localWidth + 1, height: height * 0.235, z: -1.5,
                       anchor: CGPoint(x: 0.5, y: 1))
            let row = ShrineProcession(schedule: rose.homecoming, rings: earnedFireflies.rings,
                                       still: still, gallery: gallery)
            addChild(row)
            procession = row
        }
    }

    /// Illuminate the original stone and glass texels. Carved recesses keep their
    /// shadows, while the highlights already painted into the water catch the lamps.
    private func lightStone(_ plate: SKSpriteNode, underwater: Bool) {
        let flame = restoration.contains(.firstFlame), reading = restoration.contains(.readingLamp)
        let glass = !underwater && restoration.contains(.starWindow)
        guard area == .hall, flame || reading || glass else { return }
        let frame = plate.frame
        func pool(x: CGFloat, y: CGFloat, reach: CGSize) -> SIMD4<Float> {
            return SIMD4(Float((x - frame.minX) / frame.width), Float((y - frame.minY) / frame.height),
                         Float(frame.width / reach.width), Float(frame.height / reach.height))
        }
        let reflectedY = floor - floorDepth * 0.79
        let first = pool(x: CastleObject.sanctuaryDoor.position.x + 19,
                         y: underwater ? reflectedY : floor + 33,
                         reach: CGSize(width: underwater ? 61 : 115, height: underwater ? floorDepth * 0.30 : 93))
        let second = pool(x: CastleObject.ledger.position.x + 21, y: underwater ? reflectedY : floor + 47,
                          reach: CGSize(width: underwater ? 71 : 130, height: underwater ? floorDepth * 0.31 : 105))
        let strength = SIMD4<Float>(flame ? 1 : 0, reading ? 1 : 0, glass ? 1 : 0, underwater ? 1 : 0)
        let uv = plate.texture?.textureRect() ?? CGRect(x: 0, y: 0, width: 1, height: 1)
        plate.shader = SKShader(source: Self.lampShader, uniforms: [
            SKUniform(name: "sourceRect", vectorFloat4: SIMD4(Float(uv.minX), Float(uv.minY), Float(uv.width), Float(uv.height))),
            SKUniform(name: "firstPool", vectorFloat4: first),
            SKUniform(name: "readingPool", vectorFloat4: second),
            SKUniform(name: "lights", vectorFloat4: strength)
        ])
    }

    private static let lampShader = """
        void main() {
            vec4 stone = SKDefaultShading();
            vec2 uv = (v_tex_coord - sourceRect.xy) / sourceRect.zw;
            float first = 1.0 - smoothstep(0.03, 1.0, length((uv - firstPool.xy) * firstPool.zw));
            float reading = 1.0 - smoothstep(0.03, 1.0, length((uv - readingPool.xy) * readingPool.zw));
            float lightness = dot(stone.rgb, vec3(0.27, 0.62, 0.11));
            // Ripples break up the warm column in the reservoir. All lights remain steady.
            float ripple = mix(1.0, 0.77 + 0.23 * cos(floor(uv.y * 200.0) * 1.9), lights.w);
            vec3 lamplight = first * lights.x * vec3(0.98, 0.42, 0.13)
                           + reading * lights.y * vec3(0.91, 0.56, 0.20);
            vec3 color = stone.rgb + lamplight * (0.095 * stone.a + lightness * 0.95) * ripple;
            // In the window the amber response follows the brightness of each pane.
            float radius = length((uv - vec2(0.5, 0.59)) * vec2(11.15, 5.575));
            float glass = lights.z * (1.0 - smoothstep(0.77, 1.10, radius));
            color += glass * (0.016 * stone.a + lightness) * vec3(0.77, 0.35, 0.05);
            gl_FragColor = vec4(color, stone.a);
        }
        """

    private func indicator(x: CGFloat, y: CGFloat) {
        // A small brass bezel and its mint jewel mark objects Loom can inspect.
        let diamond = SKSpriteNode(color: UIColor(rrHex: 0xe9d1a0), size: CGSize(width: 2.8, height: 2.8))
        diamond.position = CGPoint(x: x, y: y)
        diamond.zRotation = .pi / 4
        diamond.zPosition = -0.42
        let jewel = SKSpriteNode(color: UIColor(rrHex: 0x78bcaa), size: CGSize(width: 1.3, height: 1.3))
        diamond.addChild(jewel)
        addChild(diamond)
        markerLights.append((diamond, x))
    }

    private func furnishHall() {
        let open = restoration.opens(.sanctuary)
        let door = CastleObject.sanctuaryDoor.position.x
        // Classic's jamb sits behind the bracket light and the earned bellflowers.
        // SpriteKit may reorder equal-depth siblings when it batches textures.
        object(open ? "wicket" : "wicket_closed", x: door, y: floor - 1, scale: 0.85,
               z: art.isCel ? -1.6 : -1.61)
        object(open ? "lamp_warm" : "lamp_cold", x: door + 19, y: floor + 29, scale: 0.73)
        if open {
            sanctuaryHalo = glow(x: door + 20, y: floor + 38, width: 37, height: 40, tint: 0xffbd74, alpha: 0.47)
        }
        indicator(x: door, y: floor + 62)
        let wardrobe = CastleObject.wardrobe.position.x
        object("wardrobe", x: wardrobe, y: floor)
        object("swatches", x: wardrobe + 8, y: floor + 2, scale: 0.72, z: -1.5)
        indicator(x: wardrobe, y: floor + 54)
        // The reader stands on the real shelf at y=40. Its legs disappear under the gilt lip.
        _ = sprite("home_winder", at: CGPoint(x: 125.5, y: floor), width: 49, height: 28, z: -1.8)
        object("ledger", x: 125, y: 39.5, scale: 0.84)
        indicator(x: 125, y: 67)
        let reading = restoration.contains(.readingLamp)
        object(reading ? "lamp_warm" : "lamp_cold", x: 146, y: 54, scale: 0.73)
        if reading { readingHalo = glow(x: 146, y: 63, width: 40, height: 40, tint: 0xffd88b, alpha: 0.41) }
        let armillary = CastleObject.armillary.position.x
        object("armillary", x: armillary, y: floor)
        indicator(x: armillary, y: floor + 55)
        let gate = CGFloat(HomeMill.doorX)
        object("threshold", x: gate, y: floor - 2, scale: 0.96)
        thresholdHalo = glow(x: gate, y: floor + 32, width: 62, height: 96, tint: 0xffbf6e, alpha: 0.25)
        for side in [-1.0, 1.0] {
            _ = glow(x: gate + side * 24, y: floor + 47, width: 17, height: 23, tint: 0xffc374, alpha: 0.48)
        }
        guide = glow(x: gate, y: floor + 41, width: 7, height: 7, tint: 0xffe69c, alpha: 0.9)
        if restoration.contains(.seedling) { object("bellflowers", x: door + 15, y: floor, scale: 0.62) }
        if restoration.contains(.bellflower) { object("memorial", x: 302, y: floor, scale: 0.77) }
        if let highlight {
            let p: CGPoint
            switch highlight {
            case .firstFlame: p = CGPoint(x: door + 19, y: floor + 40)
            case .readingLamp: p = CGPoint(x: 146, y: 63)
            case .seedling: p = CGPoint(x: door + 15, y: floor + 14)
            case .bellflower: p = CGPoint(x: 302, y: floor + 24)
            case .velvetGarden: p = CGPoint(x: side + 17, y: floor + hallHeight - 25)
            case .lanternCrown: p = CGPoint(x: side + localWidth * 0.29, y: floor + hallHeight - min(84, hallHeight * 0.36) + 14)
            case .wovenBower: p = CGPoint(x: door, y: floor + 22)
            case .starWindow:
                guard let rose else { return }
                p = rose.convert(rose.center, to: self)
            }
            highlightHalo = glow(x: p.x, y: p.y, width: 60, height: 58, tint: 0xffd791, alpha: 0.57)
            if highlight == .starWindow { highlightHalo?.move(toParent: planes.group(.structure)) }
        }
    }

    private func furnishSanctuary() {
        let bed = CastleObject.nest.position.x, bell = CastleObject.memoryBell.position.x
        if restoration.contains(.wovenBower) { object("woven_bower", x: bed, y: floor - 2, z: -2) }
        object("nest", x: bed, y: floor)
        if let furnishing {
            let name = "atelier_" + furnishing.rawValue
            let size = art.image(name).size()
            sprite(name, at: CGPoint(x: bed + 51, y: floor), width: size.width * (art.isCel ? 0.71 / 3 : 0.71),
                   height: size.height * (art.isCel ? 0.71 / 3 : 0.71), z: -1.4)
        }
        indicator(x: bed, y: floor + 36)
        if restoration.contains(.seedling) {
            object("bellflowers", x: bed - 21, y: floor + 8)
            object("bellflowers", x: bed + 27, y: floor, scale: 0.71)
        }
        if restoration.contains(.bellflower) {
            object("memorial", x: bell, y: floor)
        } else {
            let empty = SKSpriteNode(color: UIColor(rrHex: 0x485854), size: CGSize(width: 30, height: 6))
            empty.position = CGPoint(x: bell, y: floor + 3)
            empty.zPosition = -1.6
            addChild(empty)
            let lip = SKSpriteNode(color: UIColor(rrHex: 0x8d927c), size: CGSize(width: 32, height: 2))
            lip.position.y = 3
            empty.addChild(lip)
        }
        indicator(x: bell, y: floor + (restoration.contains(.bellflower) ? 53 : 16))
        let door = CastleObject.hallDoor.position.x
        object("wicket", x: door, y: floor - 1)
        indicator(x: door, y: floor + 72)
        object("lamp_warm", x: door - 22, y: floor + 31, scale: 0.76)
        sanctuaryHalo = glow(x: door - 22, y: floor + 42, width: 41, height: 39, tint: 0xffcc8a, alpha: 0.41)
    }

    private func growGallery() {
        if restoration.contains(.lanternCrown) {
            // Suspend the crown beside the rose window. Its chain reaches the
            // ceiling at every aspect ratio, including the tall cover display.
            let x = side + localWidth * 0.29
            let top = floor + hallHeight + 1 + planes.travel.height
            let bottom = floor + hallHeight + 1 - min(84, hallHeight * 0.36)
            let crown = object("lantern_crown", x: x, y: bottom, scale: 0.63, z: -5)
            if art.isCel && !still {
                // The crown swings at the iron hook. Moving the anchor preserves
                // its resting world-space position and leaves the ceiling chain fixed.
                crown.position.y += crown.size.height
                crown.anchorPoint.y = 1
                swingingCrown = crown
            }
            let chainHeight = max(1, top - crown.frame.maxY + 1)
            let chain = SKSpriteNode(color: UIColor(rrHex: 0x78654c), size: CGSize(width: 0.75, height: chainHeight))
            chain.position = CGPoint(x: x, y: top - chainHeight / 2)
            chain.zPosition = -5
            addChild(chain)
            let pool = glow(x: x, y: bottom + 14, width: 53, height: 38, tint: 0xffbf74, alpha: 0.17)
            pool.zPosition = -5.1
            for node in [crown, chain, pool] { node.move(toParent: planes.group(.decoration)) }
        }
        guard restoration.contains(.velvetGarden) else { return }
        for (x, scale) in [(side + 13, 0.95), (side + localWidth - 14, 1.07)] {
            let top = floor + hallHeight + 2 + planes.travel.height * 0.4
            let leaves = object("vine_wall", x: x, y: top, scale: scale, z: -6)
            leaves.move(toParent: planes.group(.decoration))
            leaves.anchorPoint.y = 1
            if x > 160 { leaves.xScale = -1 }
            if art.isCel && !still { hangingVines.append(leaves) }
        }
        for i in 0..<4 {
            let visitor = SKSpriteNode(texture: art.frame("castle_velvet_moth", i))
            visitor.size = CGSize(width: 6, height: 4.5)
            visitor.zPosition = -0.7
            planes.group(.atmosphere).addChild(visitor)
            visitors.append(visitor)
        }
    }

    func applyDepth(_ movement: CGPoint) {
        planes.apply(movement: movement)
    }

    func render(time t: Double, playerX: CGFloat) {
        if let rose {
            rose.draw(at: t)
            #if DEBUG
            let clock = FireflyWindowScenery.sampleTime ?? t
            #else
            let clock = t
            #endif
            if let procession {
                procession.draw(at: clock, from: rose)
            }
            let n = rose.displayedTotal
            if n != previousLights {
                if previousLights >= 0, n > previousLights {
                    for ordinal in (previousLights + 1)...n {
                        let offset = (chapter.rooms.lowerBound - 1) / JourneyWorld.roomsPerWorld * FireflyWindow.lightsPerWorld
                        RushAudio.shared.landFirefly(offset + ordinal, from: earnedFireflies.origin(of: ordinal))
                    }
                }
                if previousLights >= 0, n > previousLights, n == earnedFireflies.total {
                    let ring = n.isMultiple(of: FireflyWindow.leafCount)
                    if UIAccessibility.isVoiceOverRunning {
                        let message = ring ? "The ring is full. A light is leaving the window for the shrines."
                            : "\(earnedFireflies.litLeaves) leaves are lit in the moth window."
                        UIAccessibility.post(notification: .announcement, argument: message)
                    }
                }
                previousLights = n
            }
        }
        let clock = still ? 0 : t
        if let crown = swingingCrown {
            crown.zRotation = 0.020 * sin(clock * 0.91)
        }
        for (index, vine) in hangingVines.enumerated() {
            vine.zRotation = 0.016 * sin(clock * 0.69 + Double(index) * 2.2)
        }
        let near = max(0, 1 - abs(playerX - HomeMill.doorX) / 80)
        thresholdHalo?.alpha = 0.12 + near * 0.21 + 0.023 * sin(clock * 1.8)
        sanctuaryHalo?.alpha = 0.40 + 0.055 * sin(clock * 2.05)
        readingHalo?.alpha = 0.38 + 0.04 * sin(clock * 1.75)
        guide?.position = CGPoint(x: HomeMill.doorX + sin(clock * 0.7) * 4, y: floor + 42 + sin(clock) * 4)
        for (index,node) in fireflies.enumerated() {
            let k = Double(index), phase = k * 2.399
            let x = (k + 0.5) / Double(fireflies.count) * 320 + 6 * sin(clock * 0.49 + phase)
            let y = (area == .hall ? 19 : 28) + k.truncatingRemainder(dividingBy: 4) * 15
            node.position = CGPoint(x: x, y: floor + y + 4.5 * sin(clock * 0.66 + phase))
            node.alpha = 0.43 + 0.25 * sin(clock * 0.98 + phase)
        }
        for (i, visitor) in visitors.enumerated() {
            let phase = Double(i) * 1.75, flight = clock * 0.77 + phase
            let x = area == .hall ? 32.0 + Double(i / 2) * 249 : 66 + Double(i / 2) * 144
            visitor.position = CGPoint(x: x + 13 * cos(flight), y: floor + 52 + Double(i % 2) * 17 + 7 * sin(flight * 1.3))
            visitor.xScale = sin(flight) < 0 ? 1 : -1
            visitor.texture = art.frame("castle_velvet_moth", Int(clock * 7.4 + phase) % 4)
        }
        for (i,star) in stars.enumerated() { star.alpha = 0.48 + 0.24 * sin(clock + Double(i)) }
        for marker in markerLights {
            let proximity = max(0, 1 - abs(marker.x - playerX) / 28)
            marker.node.alpha = 0.56 + 0.38 * proximity
        }
        highlightHalo?.alpha = 0.26 + (still ? 0 : 0.22 * (0.5 + 0.5 * sin(clock * 2.2)))
    }
}
