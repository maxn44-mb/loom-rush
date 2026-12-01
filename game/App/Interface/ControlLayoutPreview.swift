import SwiftUI
import RushCore

/// The settings instrument shows the lower part of the current window. Its
/// copper dividers and emblems come from the same layout as the playable room.
struct ControlLayoutPreview: View {
    @EnvironmentObject private var desk: Cabinet
    @State private var held: [RushPad] = []

    private var settings: RushControls {
        let s = desk.profile.settings
        return RushControls(size: s.controlSize, verticalOffset: s.controlLift,
                            horizontalOffset: s.controlInset, opacity: s.opacity)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(held.isEmpty ? "Try the touch zones" : held.map(\.previewLabel).joined(separator: " + "))
                .font(WorksMetal.small)
                .foregroundStyle(WorksMetal.cream).accessibilityHidden(true)
            TouchInstrument(settings: settings) { held = $0 }
        }
    }
}

private extension RushPad {
    static let handOrder: [Self] = [.left, .right, .rush, .jump]

    var previewLabel: String {
        switch self {
        case .left: "Move left"
        case .right: "Move right"
        case .rush: "Rush"
        case .jump: "Jump"
        }
    }
}

private struct TouchInstrument: UIViewRepresentable {
    let settings: RushControls
    let changed: ([RushPad]) -> Void
    func makeUIView(context: Context) -> TouchInstrumentView { TouchInstrumentView() }
    func updateUIView(_ view: TouchInstrumentView, context: Context) {
        view.changed = changed
        if view.settings != settings {
            view.settings = settings
            view.setNeedsDisplay()
        }
    }
}

private final class TouchInstrumentView: UIView {
    var settings = RushControls()
    var changed: ([RushPad]) -> Void = { _ in }
    private var contacts = PadContacts<ObjectIdentifier>()
    private var zoneFrames: [RushPad: CGRect] = [:]
    private let bridge = WorksArt.cell("bridge_brass")
    private let symbols: [UIImage]

    override init(frame: CGRect) {
        symbols = (0..<4).compactMap { WorksArt.cell("control_glyphs", frame: $0, count: 4) }
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        contentMode = .redraw
        isAccessibilityElement = true
        accessibilityLabel = "Touch control layout"
        accessibilityIdentifier = "settings.controlPreview"
        accessibilityTraits = .image
        accessibilityValue = "From left to right: move left, move right, Rush, Jump. Each symbol has a larger touch zone."
    }

    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    override func draw(_ rect: CGRect) {
        guard let window, let context = UIGraphicsGetCurrentContext(), bounds.width > 0, bounds.height > 0 else { return }
        let layout = ThumbLayout(bounds: window.bounds, safe: window.safeAreaLayoutGuide.layoutFrame, settings: settings)
        let band = layout.zones.values.reduce(CGRect.null) { $0.union($1) }
        guard band.width > 0, band.height > 0 else { return }
        let horizontal = bounds.width / band.width
        let vertical = bounds.height / band.height
        func mapped(_ rect: CGRect) -> CGRect {
            CGRect(x: (rect.minX - band.minX) * horizontal, y: (rect.minY - band.minY) * vertical,
                   width: rect.width * horizontal, height: rect.height * vertical)
        }
        context.interpolationQuality = CelPrint.active ? .high : .none
        UIColor(rrHex: 0x172830).setFill()
        context.fill(bounds)
        if let bridge {
            let h = bounds.width * bridge.size.height / bridge.size.width
            bridge.draw(in: CGRect(x: 0, y: -h * 0.12, width: bounds.width, height: h), blendMode: .normal, alpha: 0.45)
        }
        zoneFrames = layout.zones.mapValues(mapped)
        for pad in RushPad.handOrder {
            guard let region = zoneFrames[pad], let frame = layout.faces[pad] else { continue }
            let down = contacts.isHeld(pad)
            if down {
                UIColor(rrHex: 0xe2b65c).withAlphaComponent(0.22).setFill()
                context.fill(region)
            }
            if pad != .left {
                UIColor(rrHex: 0x9d8763).setFill()
                for y in stride(from: 0, to: Int(bounds.height), by: 8) {
                    context.fill(CGRect(x: region.minX.rounded(), y: CGFloat(y), width: 1, height: 3))
                }
            }
            let icon = mapped(frame)
            let side = max(13, min(region.width * 0.75, frame.width * horizontal, bounds.height * 0.76))
            let center = CGPoint(x: icon.midX, y: max(side / 2, min(bounds.height - side / 2, icon.midY)))
            if symbols.indices.contains(pad.rawValue) {
                symbols[pad.rawValue].draw(in: CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side),
                                            blendMode: .normal, alpha: down ? 1 : settings.opacity)
            }
        }
    }

    private func sample(_ touches: Set<UITouch>) {
        for touch in touches {
            let point = touch.location(in: self)
            let pad = RushPad.handOrder.first { zoneFrames[$0]?.contains(point) == true }
            let id = ObjectIdentifier(touch)
            switch touch.phase {
            case .began: contacts.begin(id, on: pad)
            case .moved: contacts.move(id, to: pad)
            case .ended: contacts.end(id)
            case .cancelled: contacts.cancel(id)
            default: break
            }
        }
        _ = contacts.takeJumpPress()
        _ = contacts.takeRushPress()
        setNeedsDisplay()
        changed(RushPad.handOrder.filter(contacts.isHeld))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { sample(touches) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { sample(touches) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { sample(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { sample(touches) }
}
