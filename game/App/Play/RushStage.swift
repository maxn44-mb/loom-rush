import SpriteKit
import RushCore
import os.signpost

/// Every actor, landing and tell shares one points-per-world-unit projection.
@MainActor
final class RushStage: SKScene {
    let world: GameWorld
    weak var surface: RushSurface?
    private let art = RoomSprites.shared
    private var castle: CastlePresentation?
    var castleWindowCenter: CGPoint? { castleScenery?.windowCenterInScene }
    private var castleScenery: HomeMillScenery?
    private var opening: CastleOpeningPlayback?
    private var openingArt: CastleOpening?
    private var bellCurtain: BellkeeperCurtain?
    private var lastSpark: LastSpark?
    private let focus = SKCameraNode()
    private var mothPerformance = MothPerformance()
    private struct PaintedPose: Equatable {
        let pilot: Pilot
        let exposure: MothExposure
        let dress: LoomDress
        let size: CGSize
    }
    private var lastPaintedPose: PaintedPose?
    private var idleSince: TimeInterval = 0
    private let painting = SKNode()
    private let paper = SKSpriteNode()
    private var sceneryDepth: SceneryDepth?
    private var depthOffset = CGPoint.zero
    private let machinery = SKSpriteNode()
    private let footprint = SKSpriteNode()
    private var movingLedges: [(platform: Platform, tile: SKSpriteNode, lamps: [SKSpriteNode])] = []
    private let chamber = SKNode(), fixtures = SKNode(), controls = SKNode(), effects = SKNode()
    private let neckSilk = SKSpriteNode(), wingSilk = SKSpriteNode()
    private let moth = SKSpriteNode(), light = SKSpriteNode(), shield = SKShapeNode()
    private let bootInk = RushBootInk()
    private var bootsReadyAt: Double?
    private let hurtWash = SKSpriteNode(color: UIColor(rrHex: 0xd35e51), size: .zero)
    private final class ActorSprite: SKSpriteNode {
        var lastRender: UInt = 0
        var silk: SKSpriteNode?
    }
    private var actors: [Int: ActorSprite] = [:]
    private var renderNumber: UInt = 0
    private var visibleWarnings = Set<Int>(), visibleSights = Set<Int>()
    private lazy var pollenCels = (0..<4).map { art.frame("prop_coin", $0) }
    private var warnings: [Int: SKSpriteNode] = [:]
    private var kickUntil: [Int: Double] = [:]
    private struct SightGeometry: Equatable {
        var start: CGPoint
        var target: CGPoint?
        var lanes: [Double]
        var angles: [Double]
        var pixel: CGFloat
    }
    private var sights: [Int: SKShapeNode] = [:]
    private var sightGeometry: [Int: SightGeometry] = [:]
    private var vents: [SKSpriteNode] = []
    private var relays: [(socket: SKSpriteNode, halo: SKSpriteNode, pilotLight: SKSpriteNode)] = []
    private var motes: [SKSpriteNode] = []
    private var padFaces: [RushPad: SKSpriteNode] = [:]
    private var rushInkMask: SKSpriteNode?
    private var nextEcho: Double = 0
    private var lastPickupTime: Double = -.infinity
    private var cameraImpulse: CGFloat = 0, squash: CGFloat = 0
    private var pixel: CGFloat = 1
    private var origin = CGPoint.zero
    private var layoutSize = CGSize.zero
    private var roomNumber = -1
    private var lastTime: TimeInterval?
    private var groundClearance: CGFloat = 0
    private var layoutRects: [RushPad: CGRect] = [:]
    private var lastSettings: RushControls?
    private var grain: UInt32 = 0x7564_4367
    #if DEBUG
    private static let stillDepthFixture = ["-qa", "-depth-still"].allSatisfy(ProcessInfo.processInfo.arguments.contains)
    private static let holdBellEntrance = ["-qa", "-hold-bell-entrance"].allSatisfy(ProcessInfo.processInfo.arguments.contains)
    private static let traceBellPerformance = ["-qa", "-record-bell"].allSatisfy(ProcessInfo.processInfo.arguments.contains)
    private var travelMarks: [SKNode] = []
    private var displayedPlanes: SceneryDepth? { openingArt?.visibleDepth ?? castleScenery?.planes ?? sceneryDepth }

    private func updateTravelMarks() {
        guard SceneryDepthInspection.showTravel, let planes = displayedPlanes else {
            if travelMarks.first?.isHidden == false { for mark in travelMarks { mark.isHidden = true } }
            return
        }
        if travelMarks.isEmpty {
            for role in SceneryPlane.allCases {
                let mark = SKNode()
                let range = SKSpriteNode(color: UIColor.white.withAlphaComponent(0.30), size: .zero)
                mark.addChild(range)
                mark.addChild(SKSpriteNode(color: .systemYellow, size: CGSize(width: 3, height: 3)))
                let label = SKLabelNode(fontNamed: "Menlo")
                label.fontSize = 8
                label.text = role.rawValue
                label.position.y = -25
                mark.addChild(label)
                mark.zPosition = 200
                addChild(mark)
                travelMarks.append(mark)
            }
        }
        for mark in travelMarks { mark.isHidden = false }
        planes.drawTravel(in: travelMarks, at: CGPoint(x: size.width/2, y: size.height/2))
    }

    private let farewellSample: TimeInterval? = {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-qa"), let key = args.firstIndex(of: "-farewell-frame"),
              args.indices.contains(key + 1), let seconds = Double(args[key + 1]), seconds.isFinite
        else { return nil }
        return min(LastSpark.duration - 0.01, max(0, seconds))
    }()
    private var frameSample = FrameSample.requested()
    private var stressEncounter: StressEncounter? =
        ["-qa", "-stress-room", "-room"].allSatisfy(ProcessInfo.processInfo.arguments.contains) ? StressEncounter() : nil
    private var lowestRushCharge = 1.0
    private var landingEdges: [(first: SKSpriteNode, last: SKSpriteNode)] = []
    #endif
    private var framePressure: TimeInterval = 0
    private var options: RushControls { surface?.settings ?? RushControls() }

    init(world: GameWorld, size: CGSize) {
        self.world = world
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = UIColor(rrHex: 0x0c1c20)
        painting.zPosition = -100
        addChild(painting)
        if art.isCel {
            paper.texture = art.image("cel_paper_finish")
            paper.zPosition = -0.5
            addChild(paper)
        }
        addChild(chamber)
        chamber.addChild(fixtures)
        chamber.addChild(effects)
        effects.zPosition = 20
        addChild(controls)
        // Insignia sit above the bridge and below the pilot, foes and shots.
        // A thumb may occupy a traversal route, but its symbol cannot mask it.
        controls.zPosition = 3.25
        footprint.texture = art.image("prop_shadow")
        footprint.zPosition = 2
        chamber.addChild(footprint)
        moth.anchorPoint = CGPoint(x: 0.50, y: 0.035)
        moth.zPosition = 8
        chamber.addChild(moth)
        for silk in [wingSilk, neckSilk] {
            silk.anchorPoint = moth.anchorPoint
            silk.zPosition = silk === wingSilk ? 0.01 : 0.02
            moth.addChild(silk)
        }
        hurtWash.zPosition = 24
        hurtWash.alpha = 0
        addChild(hurtWash)
        light.texture = art.glow
        light.blendMode = .add
        light.zPosition = 3
        chamber.addChild(light)
        shield.strokeColor = UIColor(rrHex: 0x9de0cf)
        shield.lineWidth = 1
        shield.zPosition = 7
        chamber.addChild(shield)
    }

    required init?(coder: NSCoder) { fatalError("Use init(world:size:)") }
    func resetClock() {
        lastTime = nil
        framePressure = 0
        #if DEBUG
        frameSample?.reset()
        FrameMonitor.shared.reset()
        #endif
    }

    private var movementDepthEnabled: Bool {
        options.livingDepth != .off && !options.reducedMotion && opening == nil
    }

    private func applyLivingDepth() {
        let travel = movementDepthEnabled ? MovementParallax.offset(player: world.player.position, roomStart: world.room.start) : Vec2()
        depthOffset = CGPoint(x: travel.x, y: travel.y)
        sceneryDepth?.apply(movement: depthOffset)
        castleScenery?.applyDepth(depthOffset)
        #if DEBUG
        updateTravelMarks()
        #endif
    }

    func configureCastle(_ presentation: CastlePresentation?, opening playback: CastleOpeningPlayback?) {
        let changed = castle != presentation
        castle = presentation
        if opening !== playback {
            opening = playback
            openingArt?.removeFromParent()
            openingArt = nil
            resetClock()
            if playback != nil {
                let art = CastleOpening()
                art.zPosition = 30
                addChild(art)
                openingArt = art
            }
        }
        if changed, layoutSize.width > 1 { rebuildRoom() }
        if layoutSize.width > 1 { renderOpening() }
    }

    private func renderOpening() {
        guard world.isHomeMill else { return }
        guard let opening, let openingArt else {
            controls.alpha = 1
            controls.zPosition = 3.25
            moth.isHidden = false
            light.isHidden = false
            footprint.isHidden = false
            return
        }
        let t = opening.sceneTime
        openingArt.render(sceneTime: t, elapsed: opening.elapsed, viewport: size, landing: screen(world.player.position),
                          unit: pixel, character: art.isCel && world.isHomeMill ? options.homePilot : world.character,
                          dress: options.dress, reducedMotion: options.reducedMotion,
                          reducedFlashes: options.reducedFlashes)
        moth.isHidden = t < 27.3
        footprint.isHidden = moth.isHidden
        light.isHidden = moth.isHidden
        controls.zPosition = 60
        controls.alpha = max(0, min(1, (t - 27.3) / 2.4))
        castleScenery?.render(time: opening.elapsed, playerX: world.player.position.x)
    }
    func showHandControls(_ visible: Bool) { controls.isHidden = !visible }

    func resize(to newSize: CGSize, rects: [RushPad: CGRect], groundClearance: CGFloat) {
        let resized = newSize != layoutSize || self.groundClearance != groundClearance
        guard resized || layoutRects != rects || lastSettings != options || roomNumber < 0 else { return }
        let roomNeedsLayout = resized || roomNumber < 0 || lastSettings?.reducedMotion != options.reducedMotion
            || lastSettings?.reducedFlashes != options.reducedFlashes
            || lastSettings?.livingDepth != options.livingDepth
        size = newSize
        layoutSize = newSize
        hurtWash.size = newSize
        hurtWash.position = CGPoint(x: newSize.width / 2, y: newSize.height / 2)
        layoutRects = rects
        self.groundClearance = groundClearance
        lastSettings = options

        // Project the whole simulation, including jump headroom, above the
        // service works. The single scale preserves the shape of every jump.
        let ground = world.room.platforms.first?.y ?? 0
        let available = max(1, size.height - groundClearance)
        pixel = max(0.01, min(size.width / (Tuning.width + 6), available / (Tuning.height - ground)))
        let centered = (size.height - Tuning.height * pixel) * 0.53
        origin = CGPoint(x: (size.width - Tuning.width * pixel) / 2,
                         y: max(centered, groundClearance - ground * pixel))
        if world.isHomeMill {
            // Keep all inspectable props above the thumb band. The two safe rooms only
            // need headroom for their own ledges and jumps, even in a wide window.
            let top = surface?.thumbLayout.zones.values.map(\.minY).min() ?? available
            let deck = max(groundClearance, size.height - top + 4)
            pixel = max(0.01, min(size.width / (Tuning.width + 6), (size.height - deck) / 188))
            origin = CGPoint(x: (size.width - Tuning.width * pixel) / 2, y: deck - ground * pixel)
        }
        if art.isCel {
            paper.size = size
            paper.position = CGPoint(x: size.width / 2, y: size.height / 2)
            paper.isHidden = !options.paperFinish
        }
        if roomNeedsLayout { rebuildRoom() }
        rebuildControls()
        render(input: GameInput(), delta: 0)
        renderOpening()
        if world.phase == .defeated { renderFarewell() }
    }

    private func screen(_ p: Vec2) -> CGPoint {
        CGPoint(x: origin.x + p.x * pixel, y: origin.y + p.y * pixel)
    }

    func viewPoint(_ point: Vec2, in surface: RushSurface) -> CGPoint {
        // resizeFill makes one scene point one view point. SKView's conversion
        // matrix can still be singular during its first UIKit layout pass.
        let projected = screen(point)
        return CGPoint(x: surface.bounds.minX + projected.x + chamber.position.x,
                       y: surface.bounds.maxY - projected.y - chamber.position.y)
    }

    private func dimensions(_ w: CGFloat, _ h: CGFloat) -> CGSize { CGSize(width: w * pixel, height: h * pixel) }

    private func add(_ texture: SKTexture, to parent: SKNode, at pos: CGPoint, size: CGSize,
                     z: CGFloat, anchor: CGPoint = CGPoint(x: 0.5, y: 0.5)) -> SKSpriteNode {
        let n = SKSpriteNode(texture: texture)
        n.position = pos; n.size = size; n.zPosition = z; n.anchorPoint = anchor
        parent.addChild(n)
        return n
    }

    private func rebuildRoom() {
        if roomNumber != world.room.number {
            if art.isCel {
                mothPerformance = MothPerformance()
                lastPaintedPose = nil
                let pilot = world.isHomeMill ? options.homePilot : world.character
                MothExposure.prepare(pilot: pilot, dress: options.dress,
                                     company: Set(world.room.spawns.map(\.kind)), world: world.room.journeyWorld)
            }
        }
        let changedChamber = roomNumber > 0 && roomNumber != world.room.number
        roomNumber = world.room.number
        if changedChamber {
            bootsReadyAt = nil
            moth.shader = nil
        }
        nextEcho = 0
        lastPickupTime = -.infinity
        kickUntil.removeAll(keepingCapacity:true)
        movingLedges.removeAll(keepingCapacity: true)
        fixtures.removeAllChildren()
        effects.removeAllChildren()
        vents.removeAll(keepingCapacity: true)
        relays.removeAll(keepingCapacity: true)
        motes.removeAll(keepingCapacity: true)
        let biome = world.room.biome.rawValue
        let chapter = world.room.journeyWorld
        let materialChapter = castle?.area == .hall && world.isHomeMill ? castle?.chapter ?? chapter : chapter
        let material = materialChapter == .works ? biome : materialChapter.rawValue
        castleScenery = nil
        machinery.removeFromParent()
        painting.removeAllChildren()
        painting.isHidden = world.isHomeMill
        sceneryDepth = nil
        let depth = options.reducedMotion ? LivingDepthIntensity.off : options.livingDepth
        if !world.isHomeMill {
            let planes = SceneryDepth(DepthComposition(room: world.room), viewport: size, intensity: depth, parent: painting)
            sceneryDepth = planes
            // Cover the rectangular viewport at both travel extremes with the
            // original uniform pixel scale. Overdraw includes a filtering gutter.
            let plateScale = max((size.width + 2 * planes.travel.width + 2) / 416,
                                 (size.height + 2 * planes.travel.height + 2) / 300)
            let corner = CGPoint(x: (size.width - 416*plateScale)/2, y: (size.height - 300*plateScale)/2)
            let plate = chapter == .works && art.isCel && world.room.isBoss ? "bellkeeper" : material
            DepthPlates.mount(plate, on: planes, bottomLeft: corner, nativeHeight: 300, scale: plateScale, z: 0)
            if chapter == .works && world.room.biome == .brass {
                machinery.texture = art.image("fixture_flywheel")
                // The gouache mill exposes a small turning hub in the upper-right
                // bearing. Its axle is painted at a different registration.
                let axle = art.isCel ? CGPoint(x: 351, y: 228) : CGPoint(x: 265.5, y: 182.5)
                let diameter = (art.isCel ? 23.0 : 75.0) * plateScale
                machinery.size = CGSize(width: diameter, height: diameter)
                machinery.position = CGPoint(x: corner.x + axle.x*plateScale, y: corner.y + axle.y*plateScale)
                machinery.zPosition = 0.6
                planes.group(.structure).addChild(machinery)
            }
        }
        let stage = world.room
        let floorY = stage.start.y
        if world.isHomeMill {
            let state = castle ?? CastlePresentation(area: world.castleArea ?? .hall, restoration: CastleRestoration(), highlight: nil)
            let scenery = HomeMillScenery(viewport: size, origin: origin, unit: pixel, presentation: state,
                                          reducedMotion: options.reducedMotion, reducedFlashes: options.reducedFlashes, depth: depth)
            fixtures.addChild(scenery)
            castleScenery = scenery
        } else {
            if chapter == .works {
                _ = add(art.image("service_works_" + biome), to: fixtures, at: screen(Vec2(-110, floorY - 6)),
                        size: dimensions(540, 160), z: -2, anchor: CGPoint(x: 0, y: 1))
            }
            _ = add(art.image("bridge_" + material), to: fixtures, at: screen(Vec2(0, floorY - 6)),
                    size: dimensions(Tuning.width, 256), z: -1, anchor: CGPoint(x: 0, y: 1))
            for x in [-5.0, Tuning.width + 5] where chapter == .works {
                _ = add(art.image("mooring_" + biome), to: fixtures, at: screen(Vec2(x, floorY - 5)),
                        size: dimensions(9, 28), z: 0.5, anchor: CGPoint(x: 0.5, y: 0))
            }
        }
        #if DEBUG
        landingEdges.removeAll(keepingCapacity: true)
        #endif
        for platform in stage.platforms {
            let ground = platform.id == 0
            let tex = ground ? art.bridgeLip(material) : art.image("ledge_" + material)
            let length = platform.width * pixel
            let segments = ground ? max(1, Int((length / max(1,48 * pixel)).rounded())) : 1
            let tileW = length / CGFloat(segments)
            let start = screen(Vec2(platform.x, platform.y))
            #if DEBUG
            var firstTile: SKSpriteNode?
            #endif
            for j in 0..<segments {
                let pos = CGPoint(x: start.x + CGFloat(j)*tileW, y: start.y)
                let tile = add(tex, to: fixtures, at: pos,
                        size: CGSize(width: tileW+0.15, height: (ground ? 7 : 15)*pixel),
                        z: 1, anchor: CGPoint(x: 0,y: 1))
                if let motion = platform.motion {
                    // A four-light latch shows how long the shutter will hold or take to return.
                    var lamps: [SKSpriteNode] = []
                    if motion == .shutter {
                        let center = start.x + length / 2
                        for index in 0..<4 {
                            let lamp = add(art.frame("prop_spark", 0), to: fixtures,
                                           at: CGPoint(x: center + (CGFloat(index) - 1.5) * 7 * pixel,
                                                       y: start.y - 5.5 * pixel),
                                           size: dimensions(7, 7), z: 1.2)
                            lamps.append(lamp)
                        }
                    }
                    movingLedges.append((platform, tile, lamps))
                }
                #if DEBUG
                if j == 0 { firstTile = tile }
                if j == segments - 1, let firstTile { landingEdges.append((firstTile, tile)) }
                #else
                _ = tile
                #endif
            }
            if !world.isHomeMill && chapter == .works && !ground && (platform.id + stage.number) % 3 == 0 && stage.objective != .relay {
                let variation = (stage.number + platform.id / 2) % 3
                let ornament: String
                switch stage.biome {
                case .grove: ornament = variation == 2 ? "lamp" : "leaf"
                case .brass: ornament = variation == 1 ? "valve" : "lamp"
                case .kiln: ornament = variation == 0 ? "lamp" : "valve"
                }
                let pos = screen(Vec2(platform.x + (variation == 1 ? platform.width - 10 : 10),platform.y))
                _ = add(art.image("fixture_" + ornament), to: fixtures, at: pos,
                        size: dimensions(17,17), z: 0.2, anchor: CGPoint(x:0.5,y:0))
                if ornament == "lamp" {
                    let halo = add(art.glow, to: fixtures, at: CGPoint(x:pos.x,y:pos.y + 9*pixel),
                                   size: dimensions(27,27), z:0.4)
                    halo.alpha = 0.35; halo.blendMode = .add
                }
            }
        }
        for relay in world.lamps {
            let point = screen(relay.position)
            let socket = add(art.image("relay_open"), to: fixtures, at: point, size: dimensions(22,28), z: 2)
            let glass = CGPoint(x: point.x, y: point.y + 3.5 * pixel)
            let halo = add(art.glow, to: fixtures, at: glass, size: dimensions(43,43), z: 1.5)
            halo.blendMode = .add
            let pilotLight = add(art.image("farewell_wick"), to: fixtures, at: glass,
                                 size: dimensions(4.5, 6.5), z: 2.1)
            pilotLight.anchorPoint.y = 0.25
            relays.append((socket, halo, pilotLight))
        }
        for h in stage.hazards {
            let pos = screen(Vec2(h.x + h.width / 2,h.y))
            let vent = add(art.image("fixture_vent_cold"), to: fixtures, at: pos,
                           size: CGSize(width: h.width*pixel+2*pixel,height: 21*pixel),
                           z: 2, anchor: CGPoint(x: 0.5,y: 0.06))
            vents.append(vent)
        }
        if let planes = sceneryDepth, !options.reducedMotion {
            let tint: UInt32
            switch chapter {
            case .works: tint = stage.biome == .kiln ? 0xffa47f : (stage.biome == .grove ? 0xd9e6b6 : 0xe2c5aa)
            case .royal: tint = 0xc9b9a7
            case .rooftops: tint = 0xa7b6bd
            case .clouds: tint = 0xc5d5c6
            case .dungeons: tint = 0x93a8a1
            }
            for i in 0..<(chapter == .works ? 10 : 4) {
                let n = add(art.image("prop_dust"),to: planes.group(.atmosphere),at:.zero,
                            size:dimensions(i%3==0 ? 2.1 : 1.35, i%3==0 ? 1.1 : 0.8),z:1)
                n.color = UIColor(rrHex: tint)
                n.colorBlendFactor = 1
                motes.append(n)
            }
        }
        applyLivingDepth()
        if changedChamber && !options.reducedMotion && !options.reducedFlashes {
            let veil = SKSpriteNode(color:UIColor(rrHex:0x13242c),size:size)
            veil.position = CGPoint(x:size.width/2,y:size.height/2)
            veil.alpha = 0.49; veil.zPosition = 18
            effects.addChild(veil)
            veil.run(.sequence([.fadeOut(withDuration:0.19),.removeFromParent()]))
        }
    }

    #if DEBUG
    func geometryReport(in surface: RushSurface) -> [String: Any] {
        func numbers(_ rect: CGRect) -> [CGFloat] {
            [rect.minX, rect.minY, rect.width, rect.height]
        }
        let landings = landingEdges.map { first, last in
            let a = surface.convert(convert(CGPoint.zero, from: first), from: self)
            let b = surface.convert(convert(CGPoint(x: last.size.width, y: 0), from: last), from: self)
            return [a.x, a.y, b.x, b.y]
        }
        let visible = surface.bounds.insetBy(dx: -0.5, dy: -0.5)
        let targets = (surface.superview as? RushPlayContainer)?.measuredTargets() ?? []
        return [
            "depthPlanes": displayedPlanes?.report ?? [:],
            "fireflyWindow": castleScenery?.fireflyReport ?? [:],
            "depthInput": [depthOffset.x, depthOffset.y],
            "livingDepth": ["source": movementDepthEnabled ? "movement" : "disabled",
                            "x": depthOffset.x, "y": depthOffset.y,
                            "systemReduceMotion": UIAccessibility.isReduceMotionEnabled] as [String: Any],
            "renderedPlayer": [moth.position.x + chamber.position.x, moth.position.y + chamber.position.y],
            "scenePoints": [size.width, size.height],
            "windowPoints": numbers(surface.window?.bounds ?? .zero),
            "sceneBoundsInWindow": numbers(surface.convert(surface.bounds, to: surface.window)),
            "touchSafeBounds": numbers(surface.touchSafeBounds),
            "touchTargets": targets,
            "landingEndpointsInView": landings,
            "fixedLandingsInChamber": zip(world.room.platforms, landingEdges).compactMap { platform, edge -> [CGFloat]? in
                guard platform.motion == nil else { return nil }
                // A hit can shake the entire chamber during the walk. Measure
                // each fixed ledge before that independent camera translation.
                let a = chamber.convert(CGPoint.zero, from: edge.first)
                let b = chamber.convert(CGPoint(x: edge.last.size.width, y: 0), from: edge.last)
                return [a.x, a.y, b.x, b.y]
            },
            "allLandingsVisible": landings.allSatisfy {
                visible.contains(CGPoint(x: $0[0], y: $0[1])) && visible.contains(CGPoint(x: $0[2], y: $0[3]))
            },
            "player": [world.player.position.x, world.player.position.y],
            "room": world.room.number,
            "simulationTime": world.roomTime,
            "lowestRushCharge": lowestRushCharge,
            "groundY": viewPoint(world.room.start, in: surface).y,
            "pointsPerWorldUnit": pixel
        ]
    }
    #endif

    private func polygon(_ points: [CGPoint], fill: UIColor, stroke: UIColor = .clear, width: CGFloat = 1) -> SKShapeNode {
        let p = CGMutablePath()
        guard let first = points.first else { return SKShapeNode() }
        p.move(to:first)
        for v in points.dropFirst() { p.addLine(to:v) }
        p.closeSubpath()
        let n=SKShapeNode(path:p)
        n.fillColor=fill; n.strokeColor=stroke; n.lineWidth=width
        n.isAntialiased=false
        return n
    }

    private func rebuildControls() {
        controls.removeAllChildren()
        padFaces.removeAll(keepingCapacity: true)
        rushInkMask = nil
        for (pad, rect) in layoutRects {
            let base = SKNode()
            base.position = CGPoint(x: rect.midX, y: size.height - rect.midY)
            base.alpha = max(0.2, min(1, options.opacity))
            controls.addChild(base)
            let symbol: Int
            switch pad {
            case .left: symbol = 0
            case .right: symbol = 1
            case .jump: symbol = 2
            case .rush: symbol = 3
            }
            let diameter = rect.width
            let face = add(art.frame("control_glyphs", symbol), to: base, at: .zero,
                           size: CGSize(width: diameter, height: diameter), z: 1)
            face.color = UIColor(rrHex: 0xfff3b6)
            let shadow = SKSpriteNode(texture: face.texture, color: UIColor(rrHex: 0x0c1821), size: face.size)
            shadow.colorBlendFactor = 1
            shadow.alpha = 0.82
            shadow.zPosition = -0.5
            shadow.position = CGPoint(x: 1, y: -2)
            face.addChild(shadow)
            padFaces[pad] = face
            if pad == .rush {
                // The same comet fills from tail to tip inside its enamel face.
                face.color = UIColor(rrHex: 0x4d4748)
                let freshInk = SKSpriteNode(texture: face.texture, color: .clear, size: face.size)
                let mask = SKSpriteNode(color: .white, size: face.size)
                mask.anchorPoint.x = 0
                mask.position.x = -diameter / 2
                let print = SKCropNode()
                print.maskNode = mask
                print.addChild(freshInk)
                print.zPosition = 0.1
                face.addChild(print)
                rushInkMask = mask
            }
        }
    }

    override func update(_ currentTime: TimeInterval) {
        guard let surface, size.width > 1 else { return }
        #if DEBUG
        let monitor = FrameMonitor.shared
        let measuring = frameSample != nil || monitor.isVisible
        let arrival = measuring ? CACurrentMediaTime() : 0
        defer {
            if measuring {
                let work = CACurrentMediaTime() - arrival
                let effectRoot: SKNode = openingArt ?? effects
                if monitor.isVisible {
                    monitor.record(time: arrival, workSeconds: work, view: surface, world: world, effects: effectRoot)
                }
                if frameSample?.record(time: arrival, workSeconds: work, view: surface,
                                       world: world, effects: effectRoot) == true { frameSample = nil }
            }
        }
        #endif
        let tracing = StageTrace.log.signpostsEnabled
        if tracing { os_signpost(.begin, log: StageTrace.log, name: "Stage update") }
        defer { if tracing { os_signpost(.end, log: StageTrace.log, name: "Stage update") } }
        #if DEBUG
        // Keep the underlying scene at its starting pose for paired screenshots.
        // The same SpriteKit callback and motion interpolator continue to run.
        if Self.stillDepthFixture, surface.running {
            if opening != nil { renderOpening() } else { render(input: GameInput(), delta: 0) }
            return
        }
        #endif
        if world.phase == .defeated {
            #if DEBUG
            if let farewellSample {
                if lastSpark == nil { renderFarewell() }
                if let lastSpark, lastSpark.elapsed < farewellSample {
                    lastSpark.advance(by: farewellSample - lastSpark.elapsed)
                    renderFarewell()
                }
                return
            }
            #endif
            let delta = min(0.10, max(0, currentTime - (lastTime ?? currentTime)))
            lastTime = currentTime
            let finished = lastSpark?.elapsed == LastSpark.duration
            lastSpark?.advance(by: options.reducedMotion ? delta * 3.3 : delta)
            renderFarewell()
            if !finished, lastSpark?.elapsed == LastSpark.duration { surface.gatherSpark?() }
            return
        }
        guard surface.running else { return }
        let frameInterval = max(0, currentTime - (lastTime ?? currentTime))
        let dt = min(frameInterval, Tuning.maxFrame)
        lastTime = currentTime
        let late = frameInterval * Double(max(1, surface.preferredFramesPerSecond)) > 1.6
        framePressure = late ? min(0.28, framePressure + dt) : max(0, framePressure - dt * 0.45)
        if let opening {
            opening.advance(by: frameInterval)
            renderOpening()
            return
        }
        surface.syncBellSequence()
        let input = surface.readInput()
        #if DEBUG
        if Self.holdBellEntrance, let remaining = world.bellEntranceRemaining, remaining < 1.7 {
            // Freeze one filmed exposure for assistive-technology and layout checks.
        } else if stressEncounter != nil {
            stressEncounter?.advance(world, seconds: dt, input: input)
        } else {
            world.advance(seconds: dt, input: input)
        }
        #else
        world.advance(seconds:dt,input:input)
        #endif
        let events = world.drainEvents()
        surface.syncBellSequence()
        if roomNumber != world.room.number { rebuildRoom() }
        if events.contains(where: { $0.kind == .hurt }) { showHeartLoss() }
        for event in events where world.phase != .defeated { respond(to:event) }
        render(input:input,delta:dt)
        surface.tick(events)
        #if DEBUG
        lowestRushCharge = min(lowestRushCharge, world.rushReadyFraction)
        #endif
    }

    func completeFarewell() {
        guard world.phase == .defeated, layoutSize.width > 1 else { return }
        if lastSpark == nil { renderFarewell() }
        lastSpark?.advance(by: LastSpark.duration)
        renderFarewell()
    }

    private func renderFarewell() {
        guard layoutSize.width > 1 else { return }
        let spark: LastSpark
        if let lastSpark { spark = lastSpark }
        else {
            spark = LastSpark()
            lastSpark = spark
            addChild(spark)
            addChild(focus)
            camera = focus
            chamber.position = .zero
            chamber.speed = 0.2
        }
        let still = options.reducedMotion
        let t = spark.elapsed
        let folded = spark.fraction(from: 0.20, to: 1.04)
        let vanished = spark.fraction(from: 0.71, to: 1.55)
        let at = screen(world.player.position)
        let wick = CGPoint(x: at.x + world.player.facing * 3 * pixel, y: at.y + 10 * pixel)
        controls.isHidden = true
        bootsReadyAt = nil
        moth.shader = nil
        shield.isHidden = true
        light.alpha = 0
        moth.zPosition = 34
        let cell = still || t > 0.64 ? 0 : (t > 0.30 ? 1 : 5)
        pose(world.character, cell: cell, drawing: art.isCel ? .farewell(at: t, still: still) : nil)
        moth.position = at
        moth.xScale = world.player.facing * (still ? 1 : 1 - 0.16 * folded)
        moth.yScale = still ? 1 : 1 - 0.09 * folded
        moth.zRotation = still ? 0 : -world.player.facing * 0.065 * folded
        moth.color = UIColor(rrHex: 0xffda91)
        moth.colorBlendFactor = 0.48 * vanished
        moth.alpha = 1 - vanished
        footprint.alpha = 0.55 * (1 - vanished)
        // Ease the last fraction of the projectiles' movement to rest. Gameplay
        // has already ended, so this projection cannot deal additional damage.
        let coast = still ? 0 : 0.075 * (1 - exp(-t * 5))
        for shot in world.shots {
            actors[shot.id]?.position = screen(Vec2(shot.position.x + shot.velocity.x * coast,
                                                     shot.position.y + shot.velocity.y * coast))
        }
        let focusIn = still ? 0 : spark.fraction(from: 0, to: 1.70)
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        focus.position = CGPoint(x: center.x + (wick.x - center.x) * focusIn * 0.075,
                                 y: center.y + (wick.y - center.y) * focusIn * 0.075)
        focus.setScale(1 - focusIn * 0.085)
        spark.draw(at: wick, viewport: size, unit: pixel, still: still,
                   gentleLight: options.reducedFlashes || still)
    }

    private func pose(_ pilot: Pilot, cell: Int, drawing: MothExposure?) {
        if let drawing {
            let key = PaintedPose(pilot: pilot, exposure: drawing, dress: options.dress, size: dimensions(26.4, 27.2))
            if key == lastPaintedPose { return }
            lastPaintedPose = key
        }
        moth.texture = drawing?.texture(for: pilot.rawValue) ?? art.frame("pilot_" + pilot.rawValue, cell, count: 8)
        moth.size = dimensions(26.4, 27.2)
        for (layer, item) in [(wingSilk, options.dress[.wings]), (neckSilk, options.dress[.scarf])] {
            layer.isHidden = item == nil
            if let item {
                layer.texture = drawing?.texture(for: item.rawValue) ?? art.frame("wear_" + item.rawValue, cell, count: 8)
                layer.size = moth.size
            }
        }
    }

    private func render(input:GameInput,delta:Double) {
        applyLivingDepth()
        let t=world.roomTime, player=world.player
        let opts=options
        let pos=screen(player.position)
        castleScenery?.render(time: t, playerX: player.position.x)
        for ledge in movingLedges {
            ledge.tile.position = screen(ledge.platform.origin(at: t))
            if ledge.platform.motion == .shutter {
                let state = ledge.platform.shutterState(at: t)
                ledge.tile.alpha = state.solid ? 1 : 0.12
                for (index, lamp) in ledge.lamps.enumerated() {
                    lamp.alpha = index < state.lamps ? 1 : 0.23
                }
            }
        }
        let resting = world.isHomeMill && player.grounded && abs(player.velocity.x) < 2 && !player.isRushing
        if !resting { idleSince = t }
        let idle = resting && !opts.reducedMotion ? max(0, t - idleSince - 1.6) : 0
        let curious = idle.truncatingRemainder(dividingBy: 8.4)
        var cell:Int
        if player.isRushing { cell = 5 }
        else if !player.grounded { cell = player.velocity.y >= 0 ? 5 : 6 }
        else if abs(player.velocity.x)>8 { cell = 1+Int(t*10)%4 }
        else { cell = Int(t*1.8)%5==4 ? 1 : 0 }
        if idle > 0, curious > 5.9, curious < 6.35 {
            cell = Int(curious * 12).isMultiple(of: 2) ? 5 : 1
        }
        if squash>0.075 && player.grounded && !player.isRushing && !opts.reducedMotion { cell=7 }
        let pilot = world.isHomeMill ? opts.homePilot : world.character
        var drawing = art.isCel ? mothPerformance.drawing(world: world, input: input, still: opts.reducedMotion) : nil
        if let remaining = world.bellEntranceRemaining {
            cell = 0
            if art.isCel {
                let listening = opts.reducedMotion || remaining > 2.02 ? 0 : remaining > 0.64 ? 1 : 2
                drawing = MothExposure(.acting, listening)
            }
        }
        pose(pilot, cell: cell, drawing: drawing)
        if let start = bootsReadyAt {
            let playing = bootInk.apply(to: moth, drawing: drawing, classicCell: cell, elapsed: t - start,
                                        gentle: opts.reducedMotion || opts.reducedFlashes)
            if !playing { bootsReadyAt = nil }
        }
        moth.position=pos
        let direction:CGFloat=player.facing>=0 ? 1:-1
        let compression = player.grounded ? squash : 0
        moth.xScale=direction*(1+(opts.reducedMotion ? 0 : (player.isRushing ? 0.10 : compression*1.4)))
        moth.yScale=1-(opts.reducedMotion ? 0 : (player.isRushing ? 0.15 : compression*1.5))
        moth.zRotation = opts.reducedMotion ? 0 : (player.isRushing ? -0.13 * direction : -0.034 * player.velocity.x / Tuning.runSpeed)
        if idle > 0, !art.isCel {
            // A shy bow, a slow breath, then two quick wingbeats toward the wandering light.
            let bow = max(0, 1 - abs(curious - 4.5) / 0.7)
            moth.zRotation += direction * (0.045 * sin(idle * 1.5) - 0.09 * bow)
            moth.yScale *= 0.985 + 0.015 * cos(idle * 2.2) - 0.075 * bow
        }
        moth.alpha=player.health==0 ? 0.43 : 1
        moth.color = UIColor(rrHex:0xffdfab)
        moth.colorBlendFactor = player.invulnerability > 0 && !opts.reducedFlashes ? 0.24 : 0
        if player.isRushing && !opts.reducedMotion && t >= nextEcho && effects.children.count < 65 {
            if let thread = opts.dress[.trail] {
                let texture = art.image("atelier_" + thread.rawValue)
                let stitch = add(texture, to: effects, at: CGPoint(x: pos.x - 5 * direction * pixel,
                                  y: pos.y + (11 + 2 * sin(t * 35)) * pixel), size: dimensions(8, 6), z: -13)
                stitch.xScale = direction
                stitch.alpha = 0.76
                stitch.run(.sequence([.group([.moveBy(x: -3 * direction * pixel, y: 2 * pixel, duration: 0.17),
                                               .fadeOut(withDuration: 0.19)]), .removeFromParent()]))
            } else {
                let trail = add(moth.texture!,to:effects,at:pos,size:moth.size,z:-13,anchor:moth.anchorPoint)
                trail.xScale=moth.xScale; trail.yScale=moth.yScale; trail.zRotation=moth.zRotation
                trail.color=UIColor(rrHex:0x8de7cf); trail.colorBlendFactor=1; trail.alpha=0.38
                trail.run(.sequence([.fadeOut(withDuration:0.13),.removeFromParent()]))
            }
            nextEcho = (floor(t * 30) + 1) / 30
        }
        // A contact shadow stays on the actual catchable ledge and narrows
        // with altitude. It gives the player a landing reference in mid-air.
        var landingY = world.room.start.y
        for shelf in world.room.platforms where shelf.isSolid(at: t) {
            let lip = shelf.origin(at: t)
            if lip.y <= player.position.y + 0.05 && player.position.x >= lip.x && player.position.x <= lip.x + shelf.width {
                landingY = max(landingY, lip.y)
            }
        }
        let gap = min(1, (player.position.y - landingY) / 62)
        footprint.size = dimensions(18-8*gap, 3-1.2*gap)
        footprint.position = screen(Vec2(player.position.x, landingY))
        footprint.alpha = 0.90-0.56*gap
        machinery.zRotation = opts.reducedMotion ? 0 : -t*0.16
        light.position=CGPoint(x:pos.x+direction*6*pixel,y:pos.y+11*pixel)
        // Grains caught together feed one gentle glow at the lantern.
        let glow = opts.reducedFlashes ? 0 : max(0, 1 - (t - lastPickupTime) / 0.48)
        let lightWidth = 35 + (opts.reducedMotion ? 0 : 7 * glow)
        light.size=dimensions(lightWidth,lightWidth)
        light.alpha=opts.reducedFlashes ? 0.24 : 0.28+0.04*sin(t*3)+0.18*glow
        shield.isHidden = world.shieldCharges == 0
        if !shield.isHidden {
            let r=13*pixel
            if shield.path?.boundingBox.width != 2*r { shield.path=CGPath(ellipseIn:CGRect(x:-r,y:-r,width:2*r,height:2*r),transform:nil) }
            shield.position=CGPoint(x:pos.x,y:pos.y+10*pixel);shield.alpha=0.6
        }
        squash=max(0,squash-CGFloat(delta)*1.1)
        cameraImpulse=max(0,cameraImpulse-CGFloat(delta)*19)
        chamber.position=(opts.screenShake && !opts.reducedMotion) ?
            CGPoint(x:sin(t*74)*cameraImpulse, y:cos(t*56)*cameraImpulse*0.54) : .zero

        renderNumber &+= 1
        func sprite(_ id:Int,_ texture:SKTexture,_ w:CGFloat,_ h:CGFloat,_ point:Vec2,_ z:CGFloat) -> ActorSprite {
            let node: ActorSprite
            if let current=actors[id] { node=current }
            else { node=ActorSprite();node.zPosition=z;chamber.addChild(node);actors[id]=node }
            node.lastRender = renderNumber
            if node.texture !== texture { node.texture = texture }
            let size = dimensions(w, h)
            if node.size != size { node.size = size }
            node.position = screen(point)
            return node
        }
        if let point = world.practiceLight {
            let bob = opts.reducedMotion ? 0 : 1.6 * sin(t * 2.4)
            let fly = sprite(-80, art.image("guide_wisp"), 12, 11, Vec2(point.x, point.y + bob), 10)
            fly.zRotation = opts.reducedMotion ? 0 : 0.08 * sin(t * 2.8)
        }
        visibleWarnings.removeAll(keepingCapacity: true)
        visibleSights.removeAll(keepingCapacity: true)
        for enemy in world.enemies {
            if world.isHomeMill {
                let paper = sprite(enemy.id, art.image("guide_target"), 29, 29, enemy.position, 6)
                paper.zRotation = opts.reducedMotion ? 0 : 0.058 * sin(t * 2.3)
                continue
            }
            let big=enemy.kind == .bellkeeper
            if enemy.warning > 0 { kickUntil[enemy.id] = t + enemy.warning + 0.13 }
            let striking = t < (kickUntil[enemy.id] ?? -1) ||
                (enemy.kind == .charger && abs(enemy.velocity.x) > 80) ||
                (enemy.kind == .hopper && enemy.velocity.y > 35)
            let walking = (Int(t*(enemy.kind == .moth ? 11:7))+enemy.id)%4
            let chapter = world.room.journeyWorld
            let sheet = JourneyCast.sheet(for: enemy.kind, in: chapter, cel: art.isCel)
            let frames = JourneyCast.frameCount(for: enemy.kind, in: chapter, cel: art.isCel)
            let cell: Int
            if big, let remaining = world.bellEntranceRemaining {
                let elapsed = GameWorld.bellEntranceDuration - remaining
                let entry = frames == 16 ? 6 : 0
                cell = opts.reducedMotion ? 0 : elapsed < 0.44 ? entry : elapsed < 0.77 ? 2 : elapsed < 1.44 ? 4 : elapsed < 1.73 ? 5 : 0
            } else if frames == 16 {
                let beat = opts.reducedMotion && chapter != .works ? 0 : walking
                cell = BeastPerformance.exposure(for: enemy, in: chapter, walking: beat, striking: striking,
                                                  time: t, still: opts.reducedMotion)
            } else {
                cell = enemy.warning > 0 ? 4 : (striking ? 5 : walking)
            }
            let tex = art.frame(sheet, cell, count: frames)
            // Leave room above the hawkmoth's thorax for its upright wings.
            // Its compact dive still needs a visible silhouette at combat size.
            let lanternMoth = chapter == .clouds && enemy.kind == .moth
            let unit: CGFloat = big ? 1.02 : lanternMoth ? 1.04 : enemy.kind == .charger ? 0.90 : 0.85
            let smallKeeper = enemy.kind == .bobbinSpider || enemy.kind == .giltMender || enemy.kind == .vaneFinch
            let height: CGFloat = big ? 48 : smallKeeper ? 29.25 : 25
            let n=sprite(enemy.id,tex,(big ? 51:31)*unit,height*unit,enemy.position,6)
            let facing: CGFloat = enemy.facing >= 0 ? 1:-1
            n.xScale = big && chapter == .works ? 1 : facing
            n.yScale = 1; n.zRotation = 0
            if !big && enemy.kind != .moth && enemy.kind != .bobbinSpider {
                let feet = screen(Vec2(enemy.position.x, enemy.position.y-enemy.radius))
                n.position.y = feet.y + n.size.height * 0.38
            }
            if !opts.reducedMotion {
                if big && chapter == .works {
                    n.zRotation = (enemy.warning > 0 ? 0.095 : 0.036)*sin(t*(enemy.warning > 0 ? 16:2.1))
                } else if !big && enemy.warning > 0 && enemy.kind != .sentry {
                    n.yScale = 0.91; n.xScale = facing * 1.05
                    n.position.y -= n.size.height * 0.035
                } else if enemy.kind == .hopper && abs(enemy.velocity.y) > 35 {
                    n.yScale = 1.12; n.xScale = facing * 0.92
                }
            }
            if let anchor = enemy.silkAttachment {
                let strand: SKSpriteNode
                if let silk = n.silk { strand = silk }
                else {
                    strand = SKSpriteNode(color: UIColor(rrHex: 0xc8b89c), size: .zero)
                    strand.anchorPoint = CGPoint(x: 0.5, y: 0)
                    strand.zPosition = -1; strand.alpha = 0.8
                    n.addChild(strand); n.silk = strand
                }
                strand.size = CGSize(width: max(1, pixel * 0.65), height: max(0, screen(anchor).y - n.position.y) / n.yScale)
            }
            n.color=enemy.flash>0 ? .white:UIColor(rrHex:0xff7761)
            n.colorBlendFactor = enemy.flash>0 ? (opts.reducedFlashes ? 0.15:0.65) : (enemy.warning>0 ? 0.26:0)
            n.alpha = enemy.emerging > 0 ? max(0.25, 1 - enemy.emerging) : 1
            if big, let remaining = world.bellEntranceRemaining {
                let reveal = min(1, (GameWorld.bellEntranceDuration - remaining) / 0.74)
                n.color = UIColor(rrHex: 0x33283e)
                n.colorBlendFactor = (opts.reducedFlashes ? 0.35 : 0.74) * (1 - reveal)
            }
            if big, enemy.warning > 0, drawSight(for:enemy) {
                visibleSights.insert(enemy.id)
            }
            if enemy.warning>0 || enemy.emerging>0 || enemy.isElite || enemy.marked {
                visibleWarnings.insert(enemy.id)
                let marker:SKSpriteNode
                if let current=warnings[enemy.id] { marker=current }
                else {
                    marker=SKSpriteNode(texture:art.frame("prop_warning",0));marker.zPosition=12
                    chamber.addChild(marker);warnings[enemy.id]=marker
                }
                marker.texture = art.frame(enemy.warning > 0 || enemy.emerging > 0 ? "prop_warning":(enemy.marked ? "prop_warden":"prop_crest"),0)
                marker.position=CGPoint(x:n.position.x,y:n.position.y+(big ? 28:14)*pixel)
                marker.size=enemy.marked ? dimensions(13,13):dimensions(9,9)
            }
        }
        for (id,n) in sights where !visibleSights.contains(id) {
            n.removeFromParent(); sights[id]=nil; sightGeometry[id]=nil
        }
        for (id,n) in warnings where !visibleWarnings.contains(id) { n.removeFromParent();warnings[id]=nil }
        for shot in world.shots where shot.kind != .ember || shot.position != world.bellFarewell?.position {
            let tex = art.isCel && !opts.reducedMotion
                ? art.frame("prop_" + shot.kind.rawValue, Int(t * 12 + Double(shot.id)) % 4)
                : art.projectile(shot.kind)
            let d: CGFloat
            switch shot.kind {
            case .wave: d = 18
            case .ember: d = 15
            case .hostile: d = 11
            default: d = 10
            }
            let n=sprite(shot.id,tex,d,d,shot.position,8.5)
            if shot.kind != .wave && shot.kind != .hostile {
                n.zRotation=atan2(shot.velocity.y, shot.velocity.x)
            }
        }
        let pollenPhase = Int(t * 6) % 4
        for coin in world.coins where coin.position != world.bellFarewell?.position {
            let texture = pollenCels[(pollenPhase + coin.id) % 4]
            var point = coin.position
            if !opts.reducedMotion { point.y += sin(t * 4 + Double(coin.id)) * 0.9 }
            _ = sprite(coin.id, texture, 12, 12, point, 5)
        }
        for (i,orb) in world.orbits.enumerated() {
            _ = sprite(-i-1,art.frame("prop_orbit",0),12,12,orb,8.5)
        }
        for (id,n) in actors where n.lastRender != renderNumber { n.removeFromParent();actors[id]=nil; kickUntil[id]=nil }
        for (index,relay) in relays.enumerated() where world.lamps.indices.contains(index) {
            let lit = world.lamps[index].lit
            relay.socket.texture = art.image(lit ? "relay_lit":"relay_open")
            let phase = t * 3.8 + Double(index) * 2.1
            let flicker = opts.reducedMotion || opts.reducedFlashes ? 0 :
                0.65 * sin(phase) + 0.35 * sin(phase * 1.91)
            relay.pilotLight.isHidden = lit
            relay.pilotLight.yScale = 1 + 0.22 * flicker
            relay.pilotLight.alpha = 0.83 + 0.17 * flicker
            relay.halo.alpha = lit ? 0.48 : 0.68 + 0.19 * flicker
        }
        let ventTex = "fixture_vent_" + (world.hazardActive ? "hot" : (world.hazardWarning ? "warn":"cold"))
        for (index, vent) in vents.enumerated() {
            vent.texture = art.image(ventTex)
            let movingFlame = world.hazardActive && !opts.reducedMotion
            let beat = (Int(t * 12) + 3 * index) % Self.flameExposures.count
            let shape = movingFlame ? Self.flameExposures[beat] : nil
            if vent.warpGeometry !== shape { vent.warpGeometry = shape }
        }
        for (i,n) in motes.enumerated() {
            let grove = world.room.biome == .grove
            let phase = Double(i) * 2.27
            let x=(Double(i*47)+32+sin(t*0.6+phase)*(grove ? 10:3)+t*(grove ? 2:0.5)).truncatingRemainder(dividingBy:320)
            let cycle = (Double(i*37)+t*(world.room.biome == .kiln ? 11:4)).truncatingRemainder(dividingBy:265)
            let y = grove ? 265-cycle : cycle
            n.position=screen(Vec2(x,y))
            n.alpha = (0.22 + 0.12*sin(t*1.6+phase)) * min(1, cycle/12, (265-cycle)/12)
            n.zRotation = grove ? sin(t+phase) : 0.35
        }
        renderBellSequence()
        rushInkMask?.xScale = min(1, max(0, world.rushReadyFraction))
        let pilotFrame = moth.frame.offsetBy(dx: chamber.position.x, dy: chamber.position.y)
        for (pad, face) in padFaces {
            let down = (pad == .left && input.move < -0.1) || (pad == .right && input.move > 0.1) ||
                       (pad == .jump && input.jumpHeld) || (pad == .rush && player.isRushing)
            face.colorBlendFactor = pad == .rush ? 0.82 : (down ? 0.32 : 0)
            face.position.y = down && !opts.reducedMotion ? -1.5 : 0
            face.setScale(down && !opts.reducedMotion ? 0.91 : 1)
            guard let center = face.parent?.position, let target = layoutRects[pad] else { continue }
            let dx = max(0, pilotFrame.minX - center.x, center.x - pilotFrame.maxX)
            let dy = max(0, pilotFrame.minY - center.y, center.y - pilotFrame.maxY)
            let clear = min(1, hypot(dx, dy) / (target.width * 0.30))
            let overlap: CGFloat = down ? 0.23 : 0.06
            face.alpha = overlap + (1 - overlap) * clear
        }
    }

    private func renderBellSequence() {
        guard world.bellSequenceActive,
              let position = world.bellFarewell?.position ?? world.enemies.first(where: { $0.kind == .bellkeeper })?.position else {
            bellCurtain?.removeFromParent()
            bellCurtain = nil
            return
        }
        let curtain: BellkeeperCurtain
        if let bellCurtain { curtain = bellCurtain }
        else {
            curtain = BellkeeperCurtain()
            bellCurtain = curtain
            chamber.addChild(curtain)
        }
        curtain.render(entrance: world.bellEntranceRemaining, farewell: world.bellFarewell, chapter: world.room.journeyWorld,
                       point: screen(position), unit: pixel, reducedMotion: options.reducedMotion,
                       reducedFlashes: options.reducedFlashes)
    }

    private func drawSight(for enemy: Enemy) -> Bool {
        let lanes = enemy.bellSweepLanes, angles = enemy.bellRingAngles
        let target = enemy.aimPoint.map(screen)
        let aimedPeal = target != nil && lanes.isEmpty && world.room.journeyWorld == .works
        guard aimedPeal || !lanes.isEmpty || !angles.isEmpty else { return false }
        let a = screen(enemy.position)
        let geometry = SightGeometry(start:a,target:target,lanes:lanes,angles:angles,
                                     pixel:pixel)
        let line: SKShapeNode
        if let existing = sights[enemy.id] { line = existing }
        else {
            line = SKShapeNode()
            line.strokeColor = UIColor(rrHex:0xffad87); line.zPosition=5
            line.isAntialiased=false; chamber.addChild(line); sights[enemy.id]=line
        }
        // The bell locks its angles at the beginning of a phrase. Grow the
        // radial marks around its centre, preserving the actual shot bearings.
        let grow = angles.isEmpty || options.reducedMotion ? 1 : 1 + 0.18 * max(0, 0.8-enemy.warning)
        line.setScale(grow); line.alpha = 0.84
        if sightGeometry[enemy.id] == geometry { return true }
        sightGeometry[enemy.id] = geometry
        line.position=a; line.lineWidth=max(1,pixel)
        let path = CGMutablePath()
        for y in lanes {
            let laneY = screen(Vec2(enemy.position.x,y)).y-a.y
            for side in [-1.0,1.0] {
                path.move(to:CGPoint(x:side*3*pixel,y:laneY))
                path.addLine(to:CGPoint(x:side*15*pixel,y:laneY))
                path.move(to:CGPoint(x:side*10*pixel,y:laneY+3*pixel))
                path.addLine(to:CGPoint(x:side*15*pixel,y:laneY))
                path.addLine(to:CGPoint(x:side*10*pixel,y:laneY-3*pixel))
            }
        }
        let bearings = aimedPeal ? enemy.bellAimAngles : angles
        for angle in bearings {
            let dx = cos(angle), dy = sin(angle)
            func at(_ r:CGFloat, _ side:CGFloat) -> CGPoint {
                CGPoint(x:(dx*r-dy*side)*pixel,y:(dy*r+dx*side)*pixel)
            }
            path.move(to:at(22,-2.4)); path.addLine(to:at(27,0)); path.addLine(to:at(22,2.4))
        }
        line.path=path
        return true
    }

    private func noise() -> CGFloat {
        grain = grain &* 1664525 &+ 1013904223
        return CGFloat(grain >> 8) / CGFloat(1 << 24)
    }

    // Hold the lower grate in every drawing. The left and right tongues rise
    // on different beats, with the tip bending farther than the flame root.
    private static let flameExposures: [SKWarpGeometryGrid] = {
        let poses: [(lean: Float, left: Float, right: Float)] = [
            (-0.08, 0.06, -0.10), (-0.13, 0.13, -0.05), (-0.04, 0.04, 0.06),
            (0.07, -0.09, 0.13), (0.11, -0.14, 0.08), (0.03, -0.04, -0.04)
        ]
        let source: [SIMD2<Float>] = [0, 0.38, 0.68, 1].flatMap { (y: Float) in
            [0, 0.5, 1].map { SIMD2<Float>($0, y) }
        }
        return poses.map { pose in
            let destination = source.map { vertex in
                let lift = max(0, (vertex.y - 0.38) / 0.62)
                let height = pose.left + (pose.right - pose.left) * vertex.x
                return vertex + SIMD2<Float>(pose.lean * lift * lift, height * lift)
            }
            return SKWarpGeometryGrid(columns: 2, rows: 3, sourcePositions: source, destinationPositions: destination)
        }
    }()

    private func showHeartLoss() {
        guard !options.reducedFlashes else { return }
        let fade = SKAction.fadeOut(withDuration: 0.29)
        fade.timingMode = .easeOut
        hurtWash.run(.sequence([.fadeAlpha(to: 0.14, duration: 0.065), fade]), withKey: "heartLoss")
    }

    private func respond(to event:GameEvent) {
        let opts=options
        #if DEBUG
        if Self.traceBellPerformance, world.room.isBoss,
           [.bossIntro, .bossReady, .bossDefeat, .roomClear].contains(event.kind) {
            print("Bell exposure \(event.kind.rawValue) host=\(CACurrentMediaTime()) room=\(world.room.number) combat=\(world.roomTime) position=\(event.position.x),\(event.position.y) pollen=\(world.stats.coins) bells=\(world.stats.bosses)")
        }
        #endif
        var count=0, reach:CGFloat=11, tint:UInt32=0xffcf84
        if art.isCel {
            mothPerformance.observe(event.kind, at: world.roomTime)
            if !opts.reducedMotion, framePressure < 0.065 {
                switch event.kind {
                case .land, .rush:
                    let rushing = event.kind == .rush
                    let name = rushing ? "cel_rush_lines" : "cel_foot_dust"
                    let size = rushing ? dimensions(28, 11) : dimensions(15, 8)
                    var point = screen(event.position)
                    point.x -= world.player.facing * (rushing ? 10 : 4) * pixel
                    point.y += (rushing ? 8 : 2) * pixel
                    if effects.children.count < 65 {
                        let drawing = add(art.frame(name, 0), to: effects, at: point, size: size, z: -13)
                        drawing.xScale = world.player.facing
                        drawing.run(.sequence([.animate(with: (0..<4).map { art.frame(name, $0) },
                                                        timePerFrame: 1 / 24.0), .removeFromParent()]))
                    }
                default: break
                }
            }
        }
        switch event.kind {
        case .jump: count=3;reach=8;tint=0xd8e7ba
        case .land: count=4;reach=10;squash=0.11
        case .hit: count=3;reach=9;tint=0xffd9a3
        case .kill:
            if let foe = event.defeatedEnemy, foe.kind != .bellkeeper { dismiss(foe, at: event.position) }
            // Let the actual flame-shaped projectiles carry an Ash Bloom kill.
            count = world.upgrades[.afterburn, default: 0] > 0 ? 0 : 8
            reach = 18; tint = 0xffaa7e
        case .hurt: count=8;reach=16;tint=0xff8873;cameraImpulse=2.4*pixel
        case .coin:
            lastPickupTime = world.roomTime
            count=2;reach=6
        case .stomp:
            count=7;reach=15;cameraImpulse=1.3*pixel
            ring(at:event.position,tint:0x8ee5cd)
        case .shield: count=7;reach=14;tint=0x96ecd2
        case .bossDefeat: break // The on-model bow, bell release and peals own this beat.
        case .death: count=13;reach=23
        case .pulse: count=5;reach=15;ring(at:event.position,tint:0xffbb79)
        case .spark:
            if let target=event.target { arc(from:event.position,to:target) }
        case .rushReady:
            bootsReadyAt = world.roomTime
        case .rush:
            // The streak starts where the player pushed off. The short after-
            // images track the actual curved flight and stop at room edges.
            count = 3; reach = 7
            switch opts.dress[.trail] {
            case .honeyStitch: tint = 0xffcf87
            case .starLace: tint = 0xd9adcd
            default: tint = 0xb9f4df
            }
            if let target = event.target, target.x != event.position.x {
                let direction = target.x > event.position.x ? 1.0 : -1.0
                slash(at:event.position, towards:Vec2(event.position.x+direction*14,event.position.y),tint:tint)
            }
        case .parry:
            count = 8; reach = 17; tint = 0xa7f8de
            if let target = event.target { slash(at:event.position,towards:target,tint:tint) }
            impactMark(at:event.position)
        case .bellSweep:
            if let floor = event.target { ring(at:floor,tint:0xff997c) }
        case .bellAim,.bellRing:
            // The locked sight remains at the boss for the entire wind-up.
            break
        case .lampLit:
            count=7; reach=17; tint=0xacead3; ring(at:event.position,tint:tint)
        case .fire:
            if let target = event.target { slash(at:event.position,towards:target,tint:0xffd797) }
        case .roomClear:
            if world.phase != .draft, !opts.reducedMotion { sendCourier(from: event.position) }
        case .roomEnter,.upgrade,.bossIntro,.bossReady: break
        }
        if opts.reducedMotion { count=min(1,count) }
        if framePressure >= 0.065 { count /= 2 }
        count=min(count,max(0,80-effects.children.count))
        let center=screen(event.position)
        for _ in 0..<count {
            let angle=noise()*2*CGFloat.pi
            let dist=reach*(0.3+noise()*0.7)*pixel
            let n=SKSpriteNode(texture:art.frame("prop_spark",0))
            let scale:CGFloat=opts.reducedMotion ? 3 : 2+noise()*4
            n.position=center;n.size=dimensions(scale,scale)
            n.color=UIColor(rrHex:tint);n.colorBlendFactor=0.75
            n.blendMode = .alpha
            effects.addChild(n)
            let lifetime=0.12+Double(noise())*0.19
            let motion=SKAction.moveBy(x:cos(angle)*dist,y:sin(angle)*dist+2*pixel,duration:lifetime)
            motion.timingMode = .easeOut
            n.run(.sequence([.group([motion,.fadeOut(withDuration:lifetime)]),.removeFromParent()]))
        }
    }

    private func dismiss(_ foe: DefeatedEnemy, at point: Vec2) {
        let actor = actors[foe.id]
        let reel = JourneyCast.sheet(for: foe.kind, in: world.room.journeyWorld, cel: art.isCel)
        let frames = JourneyCast.frameCount(for: foe.kind, in: world.room.journeyWorld, cel: art.isCel)
        if let direction = foe.rushDirection {
            let texture = art.frame(reel, frames >= 16 ? 7 : 5, count: frames)
            let pose = add(texture, to: effects, at: actor?.position ?? screen(point),
                           size: actor?.size ?? dimensions(26, 22), z: -13)
            pose.xScale = foe.facing
            if options.reducedMotion {
                pose.run(.sequence([.wait(forDuration: 0.12), .fadeOut(withDuration: 0.16), .removeFromParent()]))
                return
            }
            // Clear the physical viewport, including the gutters on wide displays.
            let edge = direction < 0 ? -pose.size.width : size.width + pose.size.width
            let travel = edge - pose.position.x
            let duration = min(0.54, max(0.28, abs(travel) / (760 * pixel)))
            let arc = CGMutablePath()
            arc.move(to: .zero)
            arc.addQuadCurve(to: CGPoint(x: travel, y: 10 * pixel),
                             control: CGPoint(x: travel * 0.43, y: 80 * pixel))
            let kick = SKAction.follow(arc, asOffset: true, orientToPath: false, duration: duration)
            let tumble = SKAction.rotate(byAngle: -direction * 1.6, duration: duration)
            pose.run(.sequence([.group([kick, tumble]), .removeFromParent()]))
            return
        }
        guard art.isCel, !options.reducedMotion, framePressure < 0.065,
              effects.children.count < 68, frames == 16, let actor else { return }
        let exposure = add(art.frame(reel, 13, count: 16), to: effects, at: actor.position,
                           size: actor.size, z: -13)
        exposure.xScale = actor.xScale
        let finish = SKAction.animate(with: (13...15).map { art.frame(reel, $0, count: 16) },
                                      timePerFrame: 0.055)
        exposure.run(.sequence([finish, .fadeOut(withDuration: 0.09), .removeFromParent()]))
    }

    private func slash(at point: Vec2, towards target: Vec2, tint: UInt32) {
        guard effects.children.count < 74 else { return }
        let a = screen(point), b = screen(target)
        let angle = atan2(b.y-a.y,b.x-a.x)
        let n = polygon([CGPoint(x:5,y:0),CGPoint(x:10,y:1.4),CGPoint(x:19,y:0),
                         CGPoint(x:11,y:-0.9)], fill:UIColor(rrHex:tint))
        n.position=a; n.zRotation=angle; n.setScale(pixel)
        n.alpha=options.reducedFlashes ? 0.40 : 0.86
        effects.addChild(n)
        n.run(.sequence([.fadeOut(withDuration:0.09),.removeFromParent()]))
    }

    private func impactMark(at point: Vec2) {
        guard effects.children.count < 72 else { return }
        let n = add(art.image("prop_return"),to:effects,at:screen(point),
                    size:dimensions(26,26),z:2)
        n.alpha=options.reducedFlashes ? 0.65 : 1
        n.run(.sequence([.group([.scale(to:options.reducedMotion ? 1 : 1.4,duration:0.17),
                                 .fadeOut(withDuration:0.24)]),.removeFromParent()]))
    }

    private func sendCourier(from point: Vec2) {
        let wing = add(art.frame("firefly_courier", 0, count: 2), to: effects,
                       at: screen(Vec2(point.x, point.y + 12)), size: dimensions(10, 9), z: -0.25)
        let glow = add(art.glow, to: wing, at: .zero, size: dimensions(23, 23), z: -1)
        glow.color = UIColor(rrHex: 0xffbc62)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.5
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addCurve(to: CGPoint(x: 40*pixel, y: 64*pixel),
                      control1: CGPoint(x: -18*pixel, y: 24*pixel),
                      control2: CGPoint(x: 30*pixel, y: 24*pixel))
        let flight = SKAction.follow(path, asOffset: true, orientToPath: false, duration: 1.15)
        flight.timingMode = .easeInEaseOut
        let beat = SKAction.animate(with: [art.frame("firefly_courier", 0, count: 2),
                                           art.frame("firefly_courier", 1, count: 2)], timePerFrame: 0.10)
        wing.run(.repeatForever(beat))
        wing.run(.sequence([.group([flight, .sequence([.wait(forDuration: 0.76), .fadeOut(withDuration: 0.39)])]),
                            .removeFromParent()]))
    }

    private func ring(at point:Vec2,tint:UInt32) {
        guard effects.children.count<76 else { return }
        let r=options.reducedMotion ? 13*pixel : 6*pixel
        let n=SKShapeNode(ellipseOf:CGSize(width:r*2,height:r*1.3))
        n.position=screen(point)
        n.strokeColor=UIColor(rrHex:tint);n.lineWidth=max(1,pixel)
        n.alpha=0.7;effects.addChild(n)
        n.run(.sequence([.group([.scale(to:options.reducedMotion ? 1:4,duration:0.24),
                                  .fadeOut(withDuration:0.24)]),.removeFromParent()]))
    }

    private func arc(from start:Vec2,to end:Vec2) {
        guard effects.children.count<76 else { return }
        let a=screen(start), b=screen(end)
        let path=CGMutablePath();path.move(to:a)
        for k in 1...5 {
            let t=CGFloat(k)/5
            let jitter:CGFloat=(k==5 || options.reducedMotion) ? 0:(noise()-0.5)*6*pixel
            path.addLine(to:CGPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t+jitter))
        }
        let n=SKShapeNode(path:path);n.strokeColor=UIColor(rrHex:0xa6eed2);n.lineWidth=max(1,pixel)
        n.alpha=options.reducedFlashes ? 0.55:0.92
        effects.addChild(n)
        n.run(.sequence([.fadeOut(withDuration:0.16),.removeFromParent()]))
    }
}

/// Re-ink the leather within the registered boot toes of the current drawing.
/// The fragment keeps the sprite's original alpha and its darkest contour ink.
@MainActor
private final class RushBootInk {
    private let toes = SKUniform(name: "toes", vectorFloat4: .zero)
    private let frame = SKUniform(name: "frameRect", vectorFloat4: .zero)
    private let light = SKUniform(name: "bootLight", vectorFloat2: .zero)
    private lazy var shader = SKShader(source: """
        void main() {
            vec4 paint = SKDefaultShading();
            vec2 uv = (v_tex_coord - frameRect.xy) / frameRect.zw;
            vec2 point = vec2(uv.x, 1.0 - uv.y) * vec2(144.0, 148.0);
            vec2 first = (point - toes.xy) / vec2(13.0, 10.0);
            vec2 second = (point - toes.zw) / vec2(13.0, 10.0);
            float lamp = max((1.0 - smoothstep(0.46, 1.0, length(first))) * bootLight.x,
                             (1.0 - smoothstep(0.46, 1.0, length(second))) * bootLight.y);
            float value = max(paint.r, paint.b) / max(0.01, paint.a);
            vec3 blue = mix(vec3(0.14, 0.46, 0.76), vec3(0.63, 0.87, 1.0),
                            smoothstep(0.16, 0.70, value));
            float leather = smoothstep(0.07, 0.26, value);
            gl_FragColor = vec4(mix(paint.rgb, blue * paint.a, lamp * leather), paint.a);
        }
        """, uniforms: [toes, frame, light])

    func apply(to moth: SKSpriteNode, drawing: MothExposure?, classicCell: Int, elapsed: Double, gentle: Bool) -> Bool {
        let travel = gentle ? 0.56 : 0.42
        let separation = gentle ? 0.20 : 0.17
        guard elapsed >= 0, elapsed < travel + separation, let texture = moth.texture else {
            moth.shader = nil
            return false
        }
        func intensity(_ offset: Double) -> Float {
            let phase = min(1, max(0, (elapsed - offset) / travel))
            let envelope = sin(phase * .pi)
            return Float(envelope * envelope * (gentle ? 0.61 : 1.0))
        }
        if let drawing {
            toes.vectorFloat4Value = Self.positions(for: drawing)
        } else {
            // The classic drawings are registered in 33 × 34 pixel cells.
            toes.vectorFloat4Value = Self.classic[classicCell % Self.classic.count]
                * SIMD4(144 / 33, 148 / 34, 144 / 33, 148 / 34)
        }
        let rect = texture.textureRect()
        frame.vectorFloat4Value = SIMD4(Float(rect.minX), Float(rect.minY), Float(rect.width), Float(rect.height))
        light.vectorFloat2Value = SIMD2(intensity(0), intensity(separation))
        if moth.shader !== shader { moth.shader = shader }
        return true
    }

    // Toe centres measured in the original, right-facing 144 × 148 exposure.
    // The body transform mirrors these points along with the actual boots.
    private static let parade: [SIMD4<Float>] = [
        .init(60,136,108,131), .init(65,127,80,136), .init(59,136,108,132), .init(63,134,85,118),
        .init(28,129,87,117), .init(33,127,107,133), .init(61,122,68,137), .init(50,133,76,114),
        .init(25,118,110,121), .init(49,122,107,131), .init(66,127,75,137), .init(46,131,86,116)
    ]
    private static let flight: [SIMD4<Float>] = [
        .init(62,137,81,137), .init(48,128,62,113), .init(58,123,71,114), .init(65,119,74,121),
        .init(79,129,100,129), .init(63,137,86,137), .init(64,136,90,136), .init(40,122,49,119),
        .init(40,122,40,122), .init(40,123,52,122), .init(33,114,69,109), .init(94,134,108,118)
    ]
    private static let acting: [SIMD4<Float>] = [
        .init(68,136,90,136), .init(50,136,78,136), .init(68,136,90,136), .init(67,136,98,136),
        .init(38,133,98,129), .init(47,134,92,131), .init(82,133,102,131), .init(32,137,88,136),
        .init(71,136,81,123), .init(66,136,88,136), .init(69,136,106,111), .init(80,139,95,135)
    ]
    private static let evening: [SIMD4<Float>] = [
        .init(69,137,83,134), .init(81,137,95,136), .init(73,136,73,136), .init(79,136,90,135),
        .init(64,135,93,125), .init(59,124,69,133), .init(50,120,57,134), .init(39,132,48,128),
        .init(68,136,89,135), .init(62,137,70,137), .init(44,138,54,138), .init(82,138,82,138)
    ]
    private static let classic: [SIMD4<Float>] = [
        .init(14,30,23,31), .init(14,30,23,31), .init(8,30,25,31), .init(15,30,20,31),
        .init(14,31,22,30), .init(10,28,23,31), .init(12,25,23,28), .init(14,31,22,31)
    ]
    private static func positions(for drawing: MothExposure) -> SIMD4<Float> {
        switch drawing.reel {
        case .breath: SIMD4(58, 136, 86, 136)
        case .parade: parade[drawing.index]
        case .flight: flight[drawing.index]
        case .acting: acting[drawing.index]
        case .evening: evening[drawing.index]
        }
    }
}
