import SwiftUI

/// Type and surfaces used by the keeper's illuminated journal. Decorative
/// marks live underneath the existing buttons and never receive touches.
@MainActor enum CelPrint {
    static var active: Bool { RoomSprites.shared.isCel }
    static var sampling: Image.Interpolation { active ? .high : .none }

    nonisolated static func font(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .serif, weight: weight)
    }
}

private struct CelBoundPageKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var celBoundPage: Bool {
        get { self[CelBoundPageKey.self] }
        set { self[CelBoundPageKey.self] = newValue }
    }
}

struct CelBinding: View {
    var body: some View {
        if let image = WorksArt.cell("works_housing") {
            Image(uiImage: image).interpolation(.high)
                .resizable(capInsets: EdgeInsets(top: 29, leading: 35, bottom: 32, trailing: 33))
                .accessibilityHidden(true).allowsHitTesting(false)
        }
    }
}

struct CelRibbon: View {
    var body: some View {
        if let image = WorksArt.cell("guide_ribbon") {
            Image(uiImage: image).interpolation(.high)
                .resizable(capInsets: EdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10))
                .accessibilityHidden(true).allowsHitTesting(false)
        }
    }
}

struct CelRule: View {
    var ink = WorksMetal.brass
    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(ink.opacity(0.55)).frame(height: 0.8)
            Glyph(.pollen, ink, 8)
            Rectangle().fill(ink.opacity(0.55)).frame(height: 0.8)
        }.accessibilityHidden(true)
    }
}

struct RecordIllustration: View {
    var body: some View {
        if CelPrint.active {
            WorksSprite("fixture_lamp")
        } else {
            Image("RecordLamp").interpolation(.none).resizable().scaledToFit()
        }
    }
}

/// Tag cut from the corner of a keeper's endpaper. Its fold and double rule
/// retain their width when labels wrap or Dynamic Type enlarges a control.
struct CelTag: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, c = min(8, min(w, h) / 5)
        return Path { p in
            p.move(to: CGPoint(x: 0, y: c))
            p.addQuadCurve(to: CGPoint(x: c, y: 1), control: CGPoint(x: c, y: c))
            p.addLine(to: CGPoint(x: w-c, y: 0))
            p.addQuadCurve(to: CGPoint(x: w, y: c), control: CGPoint(x: w-c, y: c))
            p.addLine(to: CGPoint(x: w-1, y: h-c))
            p.addQuadCurve(to: CGPoint(x: w-c, y: h-1), control: CGPoint(x: w-c, y: h-c))
            p.addLine(to: CGPoint(x: c, y: h))
            p.addQuadCurve(to: CGPoint(x: 1, y: h-c), control: CGPoint(x: c, y: h-c))
            p.closeSubpath()
        }
    }
}

struct CelTicket: View {
    let fill: Color
    var rule = WorksMetal.brass
    var body: some View {
        CelTag().fill(fill)
            .overlay { CelTag().stroke(rule.opacity(0.7), lineWidth: 0.9).padding(2) }
            .accessibilityHidden(true).allowsHitTesting(false)
    }
}
