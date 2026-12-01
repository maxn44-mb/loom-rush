import SpriteKit
import RushCore

enum SceneryPlane: String, CaseIterable {
    case sky, distance, structure, decoration, atmosphere
}

#if DEBUG
@MainActor
enum SceneryDepthInspection {
    static var solo: SceneryPlane?
    static var adjustedPlane: SceneryPlane?
    static var depthMultiplier: CGFloat = 1
    static var showTravel = false
}
#endif

/// Each painted plane tracks a fraction of Loom’s displacement from the room entrance.
enum DepthComposition {
    case nave, conservatory, brass, grove, kiln, bellkeeper, arrival
    case royal, rooftops, clouds, dungeons

    var depths: [CGFloat] {
        switch self {
        case .nave:         return [0.86, 0.58, 0.32, -0.04, -0.46]
        case .conservatory: return [0.80, 0.53, 0.28, -0.06, -0.56]
        case .brass:        return [0.87, 0.61, 0.32, -0.24, -0.35]
        case .grove:        return [1.00, 0.68, 0.32, -0.45, -0.58]
        case .kiln:         return [0.78, 0.57, 0.27, -0.21, -0.36]
        case .bellkeeper:   return [0.71, 0.48, 0.23, -0.13, -0.22]
        case .arrival:      return [0.68, 0.51, 0.29, -0.39, -0.52]
        case .royal:        return [0.77, 0.54, 0.24, -0.20, -0.36]
        case .rooftops:     return [0.94, 0.69, 0.26, -0.32, -0.49]
        case .clouds:       return [0.97, 0.65, 0.29, -0.41, -0.53]
        case .dungeons:     return [0.69, 0.47, 0.20, -0.14, -0.30]
        }
    }

    init(landing chapter: JourneyWorld) {
        switch chapter {
        case .works: self = .nave
        case .royal: self = .royal
        case .rooftops: self = .rooftops
        case .clouds: self = .clouds
        case .dungeons: self = .dungeons
        }
    }

    init(room: Room) {
        if room.journeyWorld != .works { self.init(landing: room.journeyWorld); return }
        if room.isBoss { self = .bellkeeper; return }
        switch room.biome {
        case .brass: self = .brass
        case .grove: self = .grove
        case .kiln: self = .kiln
        }
    }
}

/// Each node owns only decorative children. Artwork and scripted animations keep
/// their authored coordinates; these five shared parent transforms supply depth.
@MainActor
final class SceneryDepth {
    private struct Plane {
        let role: SceneryPlane
        let node: SKNode
        let depth: CGFloat
    }

    private let planes: [Plane]
    private let unit: CGFloat
    private let intensity: LivingDepthIntensity
    private(set) var travel: CGSize
    private var lastMovement: CGPoint?

    private static func travel(in viewport: CGSize, unit: CGFloat, intensity: LivingDepthIntensity) -> CGSize {
        let short = min(viewport.width, viewport.height)
        if intensity == .active {
            return CGSize(width: min(24, short * 0.048) / unit, height: min(10, short * 0.020) / unit)
        }
        return CGSize(width: min(2.0, short * 0.0032) / unit, height: min(0.8, short * 0.0013) / unit)
    }

    init(_ composition: DepthComposition, viewport: CGSize, pointsPerUnit: CGFloat = 1,
         intensity: LivingDepthIntensity = .subtle, parent: SKNode) {
        unit = pointsPerUnit
        self.intensity = intensity
        travel = Self.travel(in: viewport, unit: pointsPerUnit, intensity: intensity)
        let depths = composition.depths
        planes = SceneryPlane.allCases.enumerated().map { index, role in
            let node = SKNode()
            parent.addChild(node)
            return Plane(role: role, node: node, depth: depths[index])
        }
    }

    func resize(to size: CGSize) {
        let next = Self.travel(in: size, unit: unit, intensity: intensity)
        guard next != travel else { return }
        travel = next
        lastMovement = nil
    }

    func group(_ role: SceneryPlane) -> SKNode {
        // Setup only; the render loop walks a fixed contiguous array.
        planes.first { $0.role == role }!.node
    }

    #if DEBUG
    private var previousSolo: SceneryPlane?
    private var previousAdjusted: SceneryPlane?
    private var previousMultiplier: CGFloat?
    #endif

    func apply(movement: CGPoint) {
        var unchanged = movement == lastMovement
        #if DEBUG
        let solo = SceneryDepthInspection.solo
        let adjusted = SceneryDepthInspection.adjustedPlane
        let multiplier = SceneryDepthInspection.depthMultiplier
        unchanged = unchanged && previousSolo == solo && previousAdjusted == adjusted && previousMultiplier == multiplier
        previousSolo = solo
        previousAdjusted = adjusted
        previousMultiplier = multiplier
        #endif
        guard !unchanged else { return }
        lastMovement = movement
        for plane in planes {
            var depth = plane.depth
            #if DEBUG
            plane.node.isHidden = solo != nil && solo != plane.role
            if adjusted == plane.role { depth = min(1, max(-1, depth * multiplier)) }
            #endif
            plane.node.position = CGPoint(x: movement.x * travel.width * depth,
                                          y: movement.y * travel.height * depth)
        }
    }

    #if DEBUG
    var report: [String: [String: [CGFloat]]] {
        Dictionary(uniqueKeysWithValues: planes.map { plane in
            let factor = plane.role == previousAdjusted ? (previousMultiplier ?? 1) : 1
            let d = min(1, max(-1, plane.depth * factor))
            return (plane.role.rawValue, [
                "offsetPoints": [plane.node.position.x * unit,
                                 plane.node.position.y * unit],
                "maximumPoints": [abs(d) * travel.width * unit, abs(d) * travel.height * unit]
            ])
        })
    }

    func drawTravel(in marks: [SKNode], at start: CGPoint) {
        for (index, plane) in planes.enumerated() {
            let mark = marks[index]
            let d = abs(plane.depth) * (plane.role == previousAdjusted ? (previousMultiplier ?? 1) : 1)
            let limit = CGSize(width: min(1,d) * travel.width * unit, height: min(1,d) * travel.height * unit)
            let rect = (mark.children[0] as! SKSpriteNode)
            rect.size = CGSize(width: max(1,2*limit.width), height: max(1,2*limit.height))
            mark.position = CGPoint(x: start.x + CGFloat(index-2)*58, y: start.y)
            mark.children[1].position = CGPoint(x: plane.node.position.x*unit,
                                                y: plane.node.position.y*unit)
        }
    }
    #endif
}

@MainActor
enum DepthPlates {
    /// Top-left rectangles in the painter's canvas. Empty transparent margins
    /// are cropped during authoring to avoid shading large transparent quads.
    private static let manifest: [String: [String: [Int]]] = {
        guard let url = Bundle.main.url(forResource: "depth_plates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let frames = try? JSONDecoder().decode([String: [String: [Int]]].self, from: data)
        else { preconditionFailure("Missing Living Depth artwork registration") }
        return frames
    }()

    // Cel paintings use the same world canvas, with independent crop rectangles.
    // Reject incomplete registration before the preference can activate this edition.
    private static let celManifest: [String: [String: [Int]]]? = {
        guard let url = Bundle.main.url(forResource: "cel_depth_plates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let table = try? JSONDecoder().decode([String: [String: [Int]]].self, from: data)
        else { return nil }
        for name in ["nave", "conservatory", "grove", "brass", "kiln", "bellkeeper", "royal", "rooftops", "clouds", "dungeons"] {
            let hall = name == "nave" || name == "conservatory"
            let width = hall ? 640 : 416, height = hall ? 320 : 300
            for role in ["sky", "distance", "structure", "decoration"] {
                guard let rect = table[name]?[role], rect.count == 4,
                      (0..<width).contains(rect[0]), (0..<height).contains(rect[1]),
                      (1...(width - rect[0])).contains(rect[2]),
                      (1...(height - rect[1])).contains(rect[3]),
                      role != "sky" || rect == [0, 0, width, height],
                      Bundle.main.url(forResource: "cel_depth_" + name + "_" + role,
                                      withExtension: "png") != nil
                else { return nil }
            }
        }
        return table
    }()

    static var celAvailable: Bool { celManifest != nil }

    @discardableResult
    static func mount(_ name: String, on planes: SceneryDepth, bottomLeft: CGPoint,
                      nativeHeight: CGFloat, scale: CGFloat, z: CGFloat) -> SKSpriteNode {
        let registration = RoomSprites.shared.isCel ? (celManifest ?? manifest) : manifest
        var wall: SKSpriteNode?
        for (index, role) in [SceneryPlane.sky, .distance, .structure, .decoration].enumerated() {
            let rect = registration[name]![role.rawValue]!
            let node = SKSpriteNode(texture: RoomSprites.shared.image("depth_" + name + "_" + role.rawValue))
            node.anchorPoint = .zero
            node.position = CGPoint(x: bottomLeft.x + CGFloat(rect[0]) * scale,
                                    y: bottomLeft.y + (nativeHeight - CGFloat(rect[1] + rect[3])) * scale)
            node.size = CGSize(width: CGFloat(rect[2]) * scale, height: CGFloat(rect[3]) * scale)
            node.zPosition = z + CGFloat(index) * 0.25
            planes.group(role).addChild(node)
            if role == .structure { wall = node }
        }
        return wall!
    }
}
