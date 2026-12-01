import SpriteKit
import UIKit
import RushCore
import RushSave

@MainActor
final class RoomSprites {
    private static var active: RoomSprites?
    static var shared: RoomSprites {
        if let active { return active }
        let classic = RoomSprites(style: .classic)
        active = classic
        return classic
    }
    static let failed = Notification.Name("RoomSprites.catalogueFailed")
    let style: VisualStyle
    var isCel: Bool { style == .inkAndCel }
    private var reportedFailure = false
    private var images: [String: SKTexture] = [:]
    private var strips: [String: [SKTexture]] = [:]
    private var projectiles: [ShotKind: SKTexture] = [:]

    static func activate(_ style: VisualStyle) -> Bool {
        if active?.style == style { return true }
        if style == .inkAndCel && celImageSizes == nil { return false }
        WorksArt.release()
        active = RoomSprites(style: style)
        return true
    }

    // Check the bundle inventory at selection, then verify decoded dimensions as each
    // painting opens. A cold launch need not open the PNG headers for every other room.
    private static let celImageSizes: [String: [Int]]? = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-qa") && args.contains("-missing-cel") { return nil }
        #endif
        guard let url = file("cel_inventory", "json"), let bytes = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([String: [Int]].self, from: bytes),
              entries["cel_pilot_wick"] != nil, entries["cel_depth_nave_sky"] != nil,
              DepthPlates.celAvailable, let root = Bundle.main.resourceURL else { return nil }
        let folders = [root, root.appendingPathComponent("RoomArt")]
        let names = Set(folders.flatMap { (try? FileManager.default.contentsOfDirectory(atPath: $0.path)) ?? [] })
        guard entries.allSatisfy({ name, size in
            size.count == 2 && size.allSatisfy { $0 > 0 } && names.contains(name + ".png")
        }) else { return nil }
        return entries
    }()

    private static func file(_ name: String, _ ext: String = "png") -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext)
            ?? Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "RoomArt")
    }

    private init(style: VisualStyle) {
        self.style = style
        guard !isCel else { return }
        // These compact sheets may first appear in the middle of a jump or a
        // boss tell. Load their PNGs before the stage receives its first tick.
        for pilot in Pilot.allCases { _ = frame("pilot_" + pilot.rawValue, 0, count: 8) }
        for foe in EnemyKind.allCases {
            let name = JourneyCast.sheet(for: foe, in: .works, cel: false)
            _ = frame(name, 0, count: JourneyCast.frameCount(for: foe, in: .works, cel: false))
        }
        for item in ["needle","ember","hostile","wave","shard","orbit","coin","spark","warning","crest","warden"] {
            _ = frame("prop_" + item, 0)
        }
        for fixture in ["prop_halo","fixture_vent_hot","fixture_vent_warn","fixture_vent_cold","relay_open","relay_lit"] {
            _ = image(fixture)
        }
        SKTexture.preload(Array(images.values)) {}
    }

    func prepareCompany(_ names: Set<String>) {
        images = images.filter { names.contains($0.key) }
        strips = strips.filter { names.contains($0.key) }
        projectiles.removeAll(keepingCapacity: true)
        let arriving = names.filter { images[$0] == nil }.map { image($0) }
        if !arriving.isEmpty { SKTexture.preload(arriving) {} }
    }

    func uiImage(_ name: String) -> UIImage? {
        let key = isCel && !name.hasPrefix("cel_") ? "cel_" + name : name
        if let url = Self.file(key), let image = UIImage(contentsOfFile: url.path) {
            if !isCel { return image }
            if let size = Self.celImageSizes?[key], let cg = image.cgImage,
               cg.width == size[0], cg.height == size[1] { return image }
        }
        if isCel, !reportedFailure {
            reportedFailure = true
            DispatchQueue.main.async { [weak self] in
                if let self, Self.active === self {
                    NotificationCenter.default.post(name: Self.failed, object: self)
                }
            }
        }
        return nil
    }

    func image(_ name: String) -> SKTexture {
        if let hit = images[name] { return hit }
        let texture: SKTexture
        if let image = uiImage(name) { texture = SKTexture(image: image) }
        else {
            assert(isCel, "Missing stage texture " + name)
            texture = SKTexture()
        }
        texture.filteringMode = isCel ? .linear : .nearest
        images[name] = texture
        return texture
    }

    func bridgeLip(_ biome: String) -> SKTexture {
        let key = "bridge_lip_" + biome
        if let hit = images[key] { return hit }
        let texture = SKTexture(rect: CGRect(x: 0, y: 19.0 / 26, width: 1, height: 7.0 / 26),
                                in: image("ground_" + biome))
        texture.filteringMode = isCel ? .linear : .nearest
        images[key] = texture
        return texture
    }

    func frame(_ name: String, _ index: Int, count: Int = 4) -> SKTexture {
        if let frames = strips[name], frames.count == count { return frames[index % count] }
        let base = image(name)
        let frames = (0..<count).map { i in
            let sub = SKTexture(rect: CGRect(x: CGFloat(i) / CGFloat(count), y: 0,
                                             width: 1 / CGFloat(count), height: 1), in: base)
            sub.filteringMode = isCel ? .linear : .nearest
            return sub
        }
        strips[name] = frames
        return frames[index % count]
    }

    var glow: SKTexture { image("prop_halo") }

    func projectile(_ kind: ShotKind) -> SKTexture {
        if let hit = projectiles[kind] { return hit }
        let texture = frame("prop_" + kind.rawValue, 0)
        projectiles[kind] = texture
        return texture
    }
}

extension UIColor {
    convenience init(rrHex code: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((code >> 16) & 255) / 255, green: CGFloat((code >> 8) & 255) / 255,
                  blue: CGFloat(code & 255) / 255, alpha: alpha)
    }
}
