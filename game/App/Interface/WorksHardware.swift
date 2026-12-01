import SwiftUI
import RushCore

enum WorksMetal {
    static let shadow = Color(uiColor: UIColor(rrHex: 0x131e27))
    static let iron = Color(uiColor: UIColor(rrHex: 0x202e35))
    static let seam = Color(uiColor: UIColor(rrHex: 0x455557))
    static let muted = Color(uiColor: UIColor(rrHex: 0xb4bcb0))
    static let brass = Color(uiColor: UIColor(rrHex: 0xf2bf7d))
    static let cream = Color(uiColor: UIColor(rrHex: 0xffefc3))
    static let copper = Color(uiColor: UIColor(rrHex: 0xf19a74))
    static let mint = Color(uiColor: UIColor(rrHex: 0x9bdbbd))
    static let iris = Color(uiColor: UIColor(rrHex: 0xdab5df))
    static let body = CelPrint.font(.body)
    static let small = CelPrint.font(.footnote)
    static let number = CelPrint.font(.subheadline, weight: .bold)
}

/// The same local PNG sheets feed SpriteKit in a room and SwiftUI in the workshop.
@MainActor enum WorksArt {
    private static weak var catalogue: RoomSprites?
    private static let sources = NSCache<NSString, UIImage>()
    private static let cells = NSCache<NSString, UIImage>()

    static func release() {
        sources.removeAllObjects()
        cells.removeAllObjects()
        catalogue = nil
    }

    static func cell(_ name: String, frame: Int = 0, count: Int = 1) -> UIImage? {
        let art = RoomSprites.shared
        if catalogue !== art {
            release()
            sources.totalCostLimit = 12 * 1024 * 1024
            cells.totalCostLimit = 8 * 1024 * 1024
            catalogue = art
        }
        let index = frame % count
        let key = "\(name)/\(count)/\(index)" as NSString
        if let image = cells.object(forKey: key) { return image }
        let sourceKey = name as NSString
        let sheet: UIImage
        if let cached = sources.object(forKey: sourceKey) {
            sheet = cached
        } else {
            guard let image = art.uiImage(name), let cg = image.cgImage else { return nil }
            sources.setObject(image, forKey: sourceKey, cost: cg.bytesPerRow * cg.height)
            sheet = image
        }
        guard let source = sheet.cgImage else { return nil }
        let width = source.width / count
        guard let crop = source.cropping(to: CGRect(x: index * width, y: 0, width: width, height: source.height)) else { return nil }
        let image = UIImage(cgImage: crop, scale: art.isCel ? 3 : 1, orientation: .up)
        cells.setObject(image, forKey: key, cost: width * source.height * 4)
        return image
    }
}

struct WorksSprite: View {
    let name: String
    let frame: Int
    let count: Int
    init(_ name: String, frame: Int = 0, count: Int = 1) {
        self.name = name
        self.frame = frame
        self.count = count
    }
    var body: some View {
        Group {
            if let cell = WorksArt.cell(name, frame: frame, count: count) {
                Image(uiImage: cell).interpolation(CelPrint.sampling).resizable().scaledToFit()
            } else { Color.clear }
        }.accessibilityHidden(true)
    }
}

struct WorksPlate<Content: View>: View {
    @Environment(\.celBoundPage) private var boundPage
    @ViewBuilder var content: Content
    var body: some View {
        let partOfSpread = CelPrint.active && boundPage
        content.padding(partOfSpread ? 6 : 16)
            .background {
                if partOfSpread {
                    Rectangle().fill(WorksMetal.brass.opacity(0.36)).frame(height: 0.8)
                        .frame(maxHeight: .infinity, alignment: .top)
                } else if CelPrint.active {
                    CelBinding()
                } else if let housing = WorksArt.cell("works_housing") {
                    Image(uiImage: housing).interpolation(.none)
                        .resizable(capInsets: EdgeInsets(top: 13, leading: 13, bottom: 13, trailing: 13))
                }
            }
            .shadow(color: .black.opacity(partOfSpread ? 0 : 0.4), radius: 0, x: 0, y: 3)
    }
}

struct WorksTitle: View {
    let title: String
    let color: Color
    @ScaledMetric private var size: CGFloat

    init(_ title: String, size: CGFloat = 24, color: Color = WorksMetal.cream) {
        self.title = title
        self.color = color
        _size = ScaledMetric(wrappedValue: size, relativeTo: .headline)
    }

    var body: some View {
        Text(title)
            .font(.system(size: size, weight: .bold, design: .serif).italic())
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct WorksAction: View {
    let title: String
    var mark: Mark = .arrow
    var primary = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Glyph(mark, primary ? WorksMetal.brass : WorksMetal.mint, primary ? 16 : 13)
                Text(title).font(CelPrint.font(primary ? .title3 : .headline, weight: .bold))
                    .foregroundStyle(primary ? WorksMetal.cream : WorksMetal.muted)
            }
            .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }.buttonStyle(CabinetPress())
    }
}

struct FittingSprite: View {
    let item: UpgradeID
    /// A new fitting needs a corresponding inventory cel in draw_fittings.py.
    private var frame: Int {
        switch item {
        case .silkSpring: 0
        case .blastSole: 1
        case .arcSpool: 2
        case .satellite: 3
        case .forkedWick: 4
        case .glasswing: 5
        case .sapMagnet: 6
        case .overclock: 7
        case .ward: 8
        case .ricochet: 9
        case .thornCrown: 10
        case .afterburn: 11
        case .heartglass: 12
        case .bounty: 13
        case .quickmatch: 14
        }
    }
    var body: some View { WorksSprite("works_fittings", frame: frame, count: 15) }
    static func tint(_ rarity: Rarity) -> Color {
        switch rarity { case .common: WorksMetal.muted; case .rare: WorksMetal.iris; case .radiant: WorksMetal.brass; case .cursed: WorksMetal.copper }
    }
}

extension View {
    /// A side cutout can move the safe rectangle's midpoint away from the artwork's
    /// midpoint. Center short captions on the scene whenever both edges still fit.
    func centeredInPlayWindow(_ insets: EdgeInsets) -> some View {
        ViewThatFits(in: .horizontal) {
            self.fixedSize(horizontal: true, vertical: false)
                .padding(.leading, max(0, insets.trailing - insets.leading))
                .padding(.trailing, max(0, insets.leading - insets.trailing))
            self
        }.frame(maxWidth: .infinity)
    }
}
