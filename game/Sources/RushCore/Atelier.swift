/// The wardrobe is purely visual. These choices never enter simulation or daily seeds.
public enum AtelierSlot: String, Sendable {
    case scarf, wings, trail, nest
}

public enum AtelierItem: String, CaseIterable, Sendable {
    case tarnSilk, honeyStitch, foxglove, dewJar, glassThread, moonStandard
    case rosehipSilk, verdigris, starLace

    private var listing: (slot: AtelierSlot, price: Int, name: String, detail: String) {
        switch self {
        case .tarnSilk: return (.scarf, 3, "Tarn silk", "A lake-blue neckerchief, finished with a little copper hem.")
        case .honeyStitch: return (.trail, 7, "Honey stitch", "A warm chain of golden stitches follows each Rush.")
        case .foxglove: return (.wings, 14, "Foxglove wings", "Violet wing silk, speckled with pale mint eyespots.")
        case .dewJar: return (.nest, 12, "Dew terrarium", "A little fern under glass, set beside the wool in Loom’s nest.")
        case .glassThread: return (.trail, 21, "Glasshouse thread", "Little petals of green glass unfurl behind a Rush.")
        case .moonStandard: return (.nest, 30, "Moonbell standard", "Hang a moon-stitched banner and brass bells beside Loom’s nest.")
        case .rosehipSilk: return (.scarf, 9, "Rosehip silk", "Madder-rose silk gathered into a forked neckerchief.")
        case .verdigris: return (.wings, 16, "Verdigris wings", "Soft patina-green wing panels with a glint of old gold in the eyespots.")
        case .starLace: return (.trail, 18, "Aster lace", "Four loops of lilac thread knot into little flowers along each Rush.")
        }
    }

    public var slot: AtelierSlot { listing.slot }
    public var price: Int { listing.price }
    public var title: String { listing.name }
    public var detail: String { listing.detail }
}

public struct LoomDress: Codable, Equatable, Sendable {
    private var choices: [String: String] = [:]
    public init() {}
    public subscript(_ slot: AtelierSlot) -> AtelierItem? {
        guard let id = choices[slot.rawValue], let item = AtelierItem(rawValue: id), item.slot == slot else { return nil }
        return item
    }

    public mutating func wear(_ item: AtelierItem) { choices[item.slot.rawValue] = item.rawValue }
    public mutating func remove(_ slot: AtelierSlot) { choices.removeValue(forKey: slot.rawValue) }
}
