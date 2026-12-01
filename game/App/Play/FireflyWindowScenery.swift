import SpriteKit
import RushCore

/// All coordinates are texels in the painted nave. The entire assembly is a
/// child of its architecture plane, including the landing point during movement.
@MainActor
final class FireflyWindowScenery: SKNode {
    // The painter's top-down y coordinates are flipped into SpriteKit's 320-texel canvas.
    private static let paneCenters: [CGPoint] = [
        CGPoint(x:320,y:224), CGPoint(x:336,y:220), CGPoint(x:351,y:207), CGPoint(x:355,y:187),
        CGPoint(x:350,y:170), CGPoint(x:337,y:158), CGPoint(x:320,y:153), CGPoint(x:303,y:158),
        CGPoint(x:289,y:170), CGPoint(x:285,y:186), CGPoint(x:287,y:207), CGPoint(x:304,y:220)
    ]
    let center = CGPoint(x: 320, y: 320 - 131)
    // Top of the rose's carved crown, measured in the same bottom-up plate coordinates.
    static let paintedCrownY: CGFloat = 254
    let homecoming: ShrineHomecoming
    private let window: FireflyWindow
    private let start: CGPoint
    private let still: Bool
    private let art = RoomSprites.shared
    private let heart = SKSpriteNode()
    private let chapterSeal = SKSpriteNode()
    private let mountedChapter: JourneyWorld?
    private let mountedGlass: SKSpriteNode?
    private let landingPanes: [CGPoint]
    private var lastWorld: JourneyWorld?
    private var leaves: [SKSpriteNode] = []
    private struct Courier {
        let body: SKSpriteNode
        let halo: SKSpriteNode
        let wing: SKSpriteNode
    }
    private var couriers: [Courier] = []
    private var lastLeaf = -1, lastRing = -1
    private(set) var displayedTotal = 0
    #if DEBUG
    // QA pairs this with the still-scene fixture so screenshots share a playhead.
    static let sampleTime: Double? = {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-qa"), args.contains("-depth-still"),
              let i = args.firstIndex(of: "-window-at"), args.indices.contains(i+1),
              let value = Double(args[i+1]), value.isFinite else { return nil }
        return min(30, max(0, value))
    }()
    var inspection: [String: Int] {
        ["leaves": lastLeaf, "rings": lastRing, "arrived": displayedTotal,
         "flying": couriers.filter { !$0.body.isHidden }.count]
    }
    #endif

    init(window: FireflyWindow, start: CGPoint, still: Bool, mountedChapter: JourneyWorld? = nil) {
        self.window = window
        homecoming = ShrineHomecoming(window)
        self.start = start
        self.still = still
        self.mountedChapter = mountedChapter
        mountedGlass = mountedChapter == nil ? nil : SKSpriteNode()
        // On the registered 336 × 360 painting the glazing lies about 88 texels
        // from its centre. The node displays three painted texels per local unit.
        landingPanes = mountedChapter != nil ? (0..<12).map { index in
            let angle = CGFloat(index) * .pi / 6
            return CGPoint(x: 320 + 29.5 * sin(angle), y: 189 + 29.5 * cos(angle))
        } : Self.paneCenters
        super.init()
        zPosition = -11
        if let mountedGlass {
            mountedGlass.position = CGPoint(x: center.x, y: center.y + 2)
            mountedGlass.size = CGSize(width: 112, height: 120)
            addChild(mountedGlass)
        }
        for point in Self.paneCenters where mountedChapter == nil {
            let pane = SKSpriteNode()
            pane.position = point
            pane.size = CGSize(width: 40, height: 40)
            addChild(pane)
            leaves.append(pane)
        }
        heart.texture = art.glow
        heart.position = center
        heart.size = CGSize(width: 44, height: 44)
        heart.blendMode = .add
        heart.colorBlendFactor = 1
        addChild(heart)
        chapterSeal.position = center
        chapterSeal.size = CGSize(width: 30, height: 32)
        chapterSeal.zPosition = 1
        addChild(chapterSeal)
        if !still {
            for _ in 0..<homecoming.arrivals {
                let body = SKSpriteNode()
                body.zPosition = 12
                let halo = SKSpriteNode(texture: art.glow)
                halo.size = CGSize(width: 27, height: 27)
                halo.color = UIColor(rrHex: 0xffba54)
                halo.colorBlendFactor = 1
                halo.blendMode = .add
                body.addChild(halo)
                let wing = SKSpriteNode(texture: art.frame("firefly_courier", 0, count: 2))
                wing.size = CGSize(width: 10, height: 9)
                body.addChild(wing)
                addChild(body)
                couriers.append(Courier(body: body, halo: halo, wing: wing))
            }
        }
        draw(at: 0)
    }

    required init?(coder: NSCoder) { fatalError("Use init(window:start:still:)") }

    func draw(at sceneTime: TimeInterval) {
        #if DEBUG
        let time = Self.sampleTime ?? sceneTime
        #else
        let time = sceneTime
        #endif
        if !still, displayedTotal == window.total, lastLeaf == window.litLeaves,
           time > homecoming.duration { return }
        var reached = homecoming.firstVisible
        var lastLanding = -Double.infinity
        for i in 0..<homecoming.arrivals {
            let landing = homecoming.landingTime(i)
            let progress = 1 - (landing - time) / 1.50
            if progress >= 1 { reached += 1; lastLanding = landing }
            guard !still else { continue }
            let fly = couriers[i]
            fly.body.isHidden = progress < 0 || progress >= 1
            guard progress >= 0, progress < 1 else { continue }
            let pane = (homecoming.firstVisible % FireflyWindow.leafCount + i) % FireflyWindow.leafCount
            let end = landingPanes[pane]
            let f = CGFloat(progress)
            let smooth = f*f*(3-2*f)
            let arc = sin(.pi*f)
            let weave = sin((3.3*f + Double(i)*0.17) * .pi) * arc
            fly.body.position = CGPoint(x: start.x + (end.x-start.x)*smooth + weave*11,
                                        y: start.y + (end.y-start.y)*smooth + arc*23)
            fly.wing.xScale = end.x < start.x ? -1 : 1
            fly.wing.texture = art.frame("firefly_courier", Int(time * 10 + Double(i)) % 2, count: 2)
            fly.halo.alpha = 0.65 + 0.15*sin(f*11)
            fly.body.setScale(0.7 + 0.55*arc)
        }
        displayedTotal = reached
        let count = reached % FireflyWindow.leafCount
        let holdingFull = reached > 0 && count == 0 && time - lastLanding < 0.65
        let lit = holdingFull ? FireflyWindow.leafCount : count
        let ring = holdingFull ? reached / FireflyWindow.leafCount - 1 : reached / FireflyWindow.leafCount
        let chapter = window.origin(of: max(1, reached))
        guard lit != lastLeaf || ring != lastRing || chapter != lastWorld else { return }
        lastWorld = chapter
        // Works retains the moth in the painted glass. Other chapters fit an
        // engraved boss over the same central lead; the twelve panes stay put.
        chapterSeal.isHidden = mountedChapter != nil || chapter == .works
        if !chapterSeal.isHidden {
            chapterSeal.texture = art.frame("chapter_glass_" + chapter.rawValue, lit, count: 13)
        }
        lastLeaf = lit
        lastRing = ring
        if let mountedChapter, let mountedGlass {
            let series = art.isCel ? "landing_glass_" : "chapter_glass_"
            mountedGlass.texture = art.frame(series + mountedChapter.rawValue, lit, count: 13)
        }
        let colors: [UInt32] = [0xffc259, 0x7aefcb, 0xffa378, 0xb0ceff]
        let tint = UIColor(rrHex: colors[ring % colors.count])
        for (i, leaf) in leaves.enumerated() {
            leaf.texture = art.frame("firefly_leaves", 2*i + (i < lit ? 1 : 0), count: 24)
            leaf.color = tint
            leaf.colorBlendFactor = i < lit && ring > 0 ? 0.42 : 0
        }
        heart.color = tint
        heart.alpha = (ring > 0 ? 0.26 : 0.02) + CGFloat(lit) * 0.021
    }
}
