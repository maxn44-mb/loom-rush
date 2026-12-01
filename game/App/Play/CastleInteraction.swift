import SpriteKit
import RushCore

struct CastlePresentation: Equatable {
    var area: CastleArea
    var chapter: JourneyWorld = .works
    var restoration: CastleRestoration
    var highlight: CastleMilestone?
    var furnishing: AtelierItem?
    var fireflies = FireflyWindow()
}

/// The scene owns frame timing. Cabinet owns the lifetime of a viewing, including
/// the bookmark written on suspension. A replay never rewinds the saved arrival.
@MainActor
final class CastleOpeningPlayback {
    private(set) var elapsed: TimeInterval
    let launchCut: Bool
    private static let firstShot = 12.0
    private static let launchDuration = 8.0
    var sceneTime: TimeInterval {
        launchCut ? Self.firstShot + elapsed * (CastleArrival.duration - Self.firstShot) / Self.launchDuration : elapsed
    }
    private var duration: TimeInterval { launchCut ? Self.launchDuration : CastleArrival.duration }
    private(set) var finished = false
    private var bookmark: Int
    private let checkpoint: (TimeInterval) -> Void
    private let completion: () -> Void

    init(from seconds: TimeInterval, launchCut: Bool, checkpoint: @escaping (TimeInterval) -> Void, completion: @escaping () -> Void) {
        self.launchCut = launchCut
        elapsed = launchCut ? max(0, seconds - Self.firstShot) * Self.launchDuration / (CastleArrival.duration - Self.firstShot) : seconds
        bookmark = Int(elapsed)
        self.checkpoint = checkpoint
        self.completion = completion
    }

    private static let descriptions: [(TimeInterval, String)] = [
        (1.2, "Moonlight on a still lake."),
        (6.0, "Loom flutters after a little amber light."),
        (15.0, "Beyond the water, one window glows in a dark castle."),
        (25.0, "Inside, Loom settles beneath a window shaped like moth wings.")
    ]

    func advance(by seconds: TimeInterval) {
        guard !finished, seconds > 0 else { return }
        let previous = elapsed
        elapsed = min(duration, elapsed + seconds)
        if UIAccessibility.isVoiceOverRunning {
            let descriptions = launchCut ? [(0.1, "Loom flies across the lake into the castle.")] : Self.descriptions
            for (time, description) in descriptions where previous < time && elapsed >= time {
                UIAccessibility.post(notification: .announcement, argument: description)
            }
        }
        if elapsed >= duration {
            finished = true
            completion()
        } else if Int(elapsed) != bookmark {
            bookmark = Int(elapsed)
            checkpoint(sceneTime)
        }
    }
}

struct CastleObjectAction {
    let id: String
    let title: String
    let hint: String
    let point: Vec2
    let width: CGFloat
    let height: CGFloat
    var isWindow = false
    let use: () -> Void
}

@MainActor
final class CastleObjectKey: UIButton {
    var object: CastleObjectAction?
    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .button
        addTarget(self, action: #selector(inspect), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }
    @objc private func inspect() { object?.use() }
    override func accessibilityActivate() -> Bool { inspect(); return true }
}

extension RushPlayContainer {
    func configureObjects(_ actions: [CastleObjectAction]) {
        let wanted = Set(actions.map(\.id))
        for (id, key) in objectKeys where !wanted.contains(id) {
            key.removeFromSuperview()
            objectKeys[id] = nil
        }
        for action in actions {
            let key: CastleObjectKey
            if let existing = objectKeys[action.id] {
                key = existing
            } else {
                key = CastleObjectKey(frame: .zero)
                objectKeys[action.id] = key
                insertSubview(key, aboveSubview: surface)
            }
            key.accessibilityIdentifier = action.id
            key.accessibilityLabel = action.title
            key.accessibilityHint = action.hint
            key.object = action
        }
        let otherElements = (accessibilityElements ?? []).filter { !($0 is CastleObjectKey) }
        accessibilityElements = actions.compactMap { objectKeys[$0.id] } + otherElements
        positionObjects()
    }

    func positionObjects() {
        guard !objectKeys.isEmpty, let stage = surface.scene as? RushStage,
              bounds.width > 1, bounds.height > 1, stage.size == surface.bounds.size else { return }
        let bandTop = surface.controlRects().values.map(\.minY).min() ?? bounds.maxY
        for key in objectKeys.values {
            guard let action = key.object else { continue }
            if action.isWindow, let center = stage.castleWindowCenter {
                let p = CGPoint(x: bounds.minX + center.x, y: bounds.maxY - center.y)
                let radius = min(60, max(24, min(bounds.width, bounds.height) * 0.077))
                key.frame = CGRect(x: p.x - radius, y: p.y - radius,
                                   width: radius * 2, height: radius * 2)
                continue
            }
            let a = stage.viewPoint(Vec2(action.point.x - action.width / 2, action.point.y + action.height / 2), in: surface)
            let b = stage.viewPoint(Vec2(action.point.x + action.width / 2, action.point.y - action.height / 2), in: surface)
            let bottom = min(b.y, bandTop)
            let height = max(44, bottom - a.y), width = max(44, b.x - a.x)
            let x = max(bounds.minX, min(bounds.maxX - width, (a.x + b.x - width) / 2))
            guard x.isFinite, bottom.isFinite, width.isFinite, height.isFinite else { continue }
            key.frame = CGRect(x: x, y: bottom - height, width: width, height: height)
        }
    }
}
