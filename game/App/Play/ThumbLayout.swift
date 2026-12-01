import UIKit
import RushCore

/// Four contiguous input regions and four separately positioned enamel symbols.
/// All coordinates are measured in the play surface, with the origin at the top left.
struct ThumbLayout {
    let zones: [RushPad: CGRect]
    let faces: [RushPad: CGRect]
    let groundClearance: CGFloat

    init(bounds: CGRect, safe: CGRect, settings: RushControls) {
        let safe = bounds.intersection(safe)
        guard !safe.isEmpty, safe.width > 0, safe.height > 0 else {
            zones = [:]; faces = [:]; groundClearance = 0
            return
        }
        let compact = safe.height < 385
        let sizeSetting = max(0.8, min(1.4, settings.size))
        let diameter = min((compact ? 40 : 51) * sizeSetting, safe.width / 6, safe.height / 5)
        let inset = max(0, min(50, settings.horizontalOffset))
        // A large screen should still let the thumb switch direction while
        // resting on its side of the bezel. The inner zones meet in the middle.
        let outer = min(safe.width * 0.25, min(123, safe.width * 0.22) + inset * 0.72)
        let splitLeft = safe.minX + outer
        let splitRight = safe.maxX - outer
        let lift = max(0, min(settings.verticalOffset, safe.height * 0.14))
        let depth = min(safe.height * 0.46, max(compact ? 101 : 132, min(208, safe.height * 0.30)) + lift * 0.65)
        func zone(_ left: CGFloat, _ right: CGFloat) -> CGRect {
            CGRect(x: left, y: safe.maxY - depth, width: right - left, height: depth)
        }
        zones = [.left: zone(safe.minX, splitLeft), .right: zone(splitLeft, safe.midX),
                 .rush: zone(safe.midX, splitRight), .jump: zone(splitRight, safe.maxX)]

        let reach = min(outer * 0.43, 43 * sizeSetting)
        let y = safe.maxY - diameter / 2 - (compact ? 2 : 4) - lift
        func face(_ x: CGFloat, _ rise: CGFloat = 0) -> CGRect {
            CGRect(x: x - diameter / 2, y: y - diameter / 2 - rise, width: diameter, height: diameter)
        }
        faces = [.left: face(splitLeft - reach), .right: face(splitLeft + reach),
                 .rush: face(splitRight - reach), .jump: face(splitRight + reach, 4)]

        // Everything below the walking surface is still part of the room.
        // Leave enough artwork for a thumb above the highest resting symbol.
        let undercroft = max(compact ? 57 : 81, min(111, safe.height * 0.14))
        groundClearance = bounds.maxY - safe.maxY + max(undercroft, diameter + lift + 20)
    }

    /// Space between the two inward-facing controls, in the same safe bounds.
    var captionWidth: CGFloat {
        guard let rightArrow = faces[.right], let rush = faces[.rush] else { return 0 }
        return max(0, rush.minX - rightArrow.maxX - 8)
    }

    /// Above the faces, leave the centre of each inner touch zone available.
    var raisedCaptionWidth: CGFloat {
        guard let right = zones[.right], let rush = zones[.rush] else { return 0 }
        return max(1, rush.midX - right.midX - 8)
    }

    func pad(at point: CGPoint) -> RushPad? {
        zones.first { $0.value.contains(point) }?.key
    }
}
