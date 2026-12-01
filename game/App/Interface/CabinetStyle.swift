import SwiftUI
import RushCore

func sparkAmount(_ count: Int) -> String {
    count == 1 ? "1 spark" : "\(count) sparks"
}

enum Ink {
    static let night = Color(red: 0.031, green: 0.081, blue: 0.091)
    static let cream = Color(red: 0.99, green: 0.95, blue: 0.82)
    static let mint = Color(red: 0.54, green: 0.89, blue: 0.72)
    static let amber = Color(red: 1.0, green: 0.75, blue: 0.32)
}

enum Mark: String, CaseIterable {
    case moth, leaf, flame, pollen, heart, clock, book, gear, flag, jump, rush, spark, shield, fork, orbit, bank, crown, spool, blast, wing, arrow, lock, bell, play, sound, silent, lamp
    static let exposure = Dictionary(uniqueKeysWithValues: allCases.enumerated().map { ($0.element, $0.offset) })

    var rows: [String] {
        switch self {
        case .moth: return ["100000001","110101011","111010111","011111110","001111100","011111110","011010110","010010010","000010000"]
        case .leaf: return ["000000011","000011111","001111101","011111011","011110111","111101110","111011100","110110000","100000000"]
        case .flame: return ["000001000","000011000","001011100","001111110","011101110","011000111","111010111","011101110","001111100"]
        case .pollen: return ["000010000","000111000","001111100","011101110","111000111","011101110","001111100","000111000","000010000"]
        case .heart: return ["000000000","011000110","111101111","111111111","111111111","011111110","001111100","000111000","000010000"]
        case .clock: return ["001111100","011000110","110010011","100010001","100011101","100000001","110000011","011000110","001111100"]
        case .book: return ["001111110","011000010","111111110","100000010","101111010","100000010","101110010","100000010","111111110"]
        case .gear: return ["000111000","010111010","111111111","011000110","111010111","011000110","111111111","010111010","000111000"]
        case .flag: return ["010000000","011110000","011111110","011111110","011110000","010000000","010000000","010000000","111000000"]
        case .jump: return ["000010000","000111000","001111100","011010110","110010011","000010000","000010000","001111100","001111100"]
        case .rush: return ["000000000","110011000","011001100","001100110","000110011","001100110","011001100","110011000","000000000"]
        case .spark: return ["000011110","000111100","001111000","011111110","000011100","000111000","001110000","011100000","010000000"]
        case .shield: return ["000010000","011111110","111111111","110010011","110010011","011111110","001111100","000111000","000010000"]
        case .fork: return ["100000001","110010011","011010110","001111100","000111000","000010000","000010000","000111000","000010000"]
        case .orbit: return ["000111100","001000010","010000001","100010001","100111001","100010010","010000100","001111110","000001110"]
        case .bank: return ["110000001","011000011","001100111","000111111","000011111","000110001","001100001","011000001","110000001"]
        case .crown: return ["000010000","100111001","110111011","111111111","011111110","001111100","001000100","001111100","000000000"]
        case .spool: return ["011111110","110000011","011111110","001111100","001001100","001111100","011111110","110000011","011111110"]
        case .blast: return ["100010001","010010010","001101100","001111100","110111011","001111100","001101100","010010010","100010001"]
        case .wing: return ["000000011","000001111","000111101","001111011","011110110","011101100","111011000","101100000","110000000"]
        case .arrow: return ["000010000","000011000","000001100","111111110","111111111","111111110","000001100","000011000","000010000"]
        case .lock: return ["000111000","001101100","011000110","011000110","011111110","011101110","011101110","011111110","000000000"]
        case .bell: return ["000010000","000111000","001111100","011111110","011111110","011111110","111111111","000000000","000111000"]
        case .play: return ["010000000","011000000","011100000","011110000","011111000","011110000","011100000","011000000","010000000"]
        case .sound, .silent: return ["000010000","000110010","001110001","111110101","111110101","111110101","001110001","000110010","000010000"]
        case .lamp: return ["000111000","001101100","000101000","001111100","011000110","011010110","011111110","001111100","011111110"]
        }
    }
}
struct Glyph: View {
    let mark: Mark
    var color: Color = Ink.mint
    var side: CGFloat = 22
    init(_ mark: Mark, _ color: Color = Ink.mint, _ side: CGFloat = 22) { self.mark = mark; self.color = color; self.side = side }
    var body: some View {
        if CelPrint.active {
            if let index = Mark.exposure[mark],
               let image = WorksArt.cell("cel_ui_marks", frame: index, count: Mark.exposure.count) {
                Image(uiImage: image).renderingMode(.template).interpolation(.high).resizable()
                    .foregroundStyle(color).frame(width: side, height: side).accessibilityHidden(true)
            }
        } else {
            classicMark
        }
    }

    private var classicMark: some View {
        Canvas { ctx,size in
            let p = size.width/9
            for (r,row) in mark.rows.enumerated() {
                for (c,v) in row.enumerated() where v == "1" {
                    ctx.fill(Path(CGRect(x:CGFloat(c)*p,y:CGFloat(r)*p,width:p+0.05,height:p+0.05)),with:.color(color))
                }
            }
        }.frame(width:side,height:side).accessibilityHidden(true)
    }
}

extension UpgradeID {
    var mark: Mark {
        switch self {
        case .silkSpring: return .jump
        case .blastSole: return .blast
        case .arcSpool: return .spool
        case .satellite: return .orbit
        case .forkedWick: return .fork
        case .glasswing: return .wing
        case .sapMagnet: return .leaf
        case .overclock: return .spark
        case .ward: return .shield
        case .ricochet: return .bank
        case .thornCrown: return .crown
        case .afterburn, .quickmatch: return .flame
        case .heartglass: return .heart
        case .bounty: return .pollen
        }
    }
}
extension Pilot {
    var mark: Mark { self == .fern ? .leaf : (self == .cinder ? .flame : .moth) }
    var loadout: String {
        switch self {
        case .wick: "Brass needle · Four hearts"
        case .fern: "Silk Spring · Air jump"
        case .cinder: "Blast Sole · Impact rings"
        }
    }
}
struct CabinetPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @EnvironmentObject private var desk: Cabinet

    func makeBody(configuration: Configuration) -> some View {
        let animate = !systemReduce && !desk.profile.settings.reducedMotion
        configuration.label
            .opacity(configuration.isPressed ? 0.74 : 1)
            .offset(x: configuration.isPressed && animate ? 2 : 0)
            .animation(animate ? .easeOut(duration: 0.10) : nil, value: configuration.isPressed)
    }
}
