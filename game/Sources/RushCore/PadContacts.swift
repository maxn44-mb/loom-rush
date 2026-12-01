/// Native touches, keyboard and the controller all drive the same four actions.
public enum RushPad: Int, CaseIterable { case left, right, jump, rush }

/// A movement finger can slide between directions or leave and re-enter the
/// lower screen. An action finger can roll from Rush to Jump and fire each once.
public struct PadContacts<Finger: Hashable> {
    private enum Role {
        case waiting, movement, action
    }
    private struct Contact {
        var role: Role = .waiting
        var pad: RushPad?
        var firedJump = false, firedRush = false
    }
    private var contacts: [Finger: Contact] = [:]
    private var jumpEdges: Set<Finger> = []
    private var rushEdges: Set<Finger> = []
    private var releasedJump = false, releasedRush = false

    public init() {}

    public mutating func begin(_ finger: Finger, on pad: RushPad?) {
        guard contacts[finger] == nil else { return }
        contacts[finger] = Contact()
        move(finger, to: pad)
    }

    public mutating func move(_ finger: Finger, to pad: RushPad?) {
        // After an interruption, late UIKit drag events belong to the old gesture.
        guard var contact = contacts[finger] else { return }
        if case .waiting = contact.role {
            guard let pad else { return }
            contact.role = (pad == .left || pad == .right) ? .movement : .action
        }
        switch contact.role {
        case .waiting:
            return
        case .movement:
            contact.pad = (pad == .left || pad == .right) ? pad : nil
        case .action:
            guard contact.pad != pad else { return }
            if pad == .jump && !contact.firedJump {
                contact.firedJump = true
                contact.pad = .jump
                jumpEdges.insert(finger)
            } else if pad == .rush && !contact.firedRush {
                contact.firedRush = true
                contact.pad = .rush
                rushEdges.insert(finger)
            } else {
                contact.pad = nil
            }
        }
        contacts[finger] = contact
    }

    public mutating func end(_ finger: Finger) {
        contacts.removeValue(forKey: finger)
        // UIKit may reuse a touch object before the next simulation tick.
        // Completed taps no longer belong to the identifier's next contact.
        if jumpEdges.remove(finger) != nil { releasedJump = true }
        if rushEdges.remove(finger) != nil { releasedRush = true }
    }

    public mutating func cancel(_ finger: Finger) {
        contacts.removeValue(forKey: finger)
        jumpEdges.remove(finger)
        rushEdges.remove(finger)
    }

    /// Convenience for callers which send pad changes followed by a nil release.
    public mutating func set(_ finger: Finger, on pad: RushPad?) {
        guard let pad else { end(finger); return }
        if contacts[finger] == nil { begin(finger, on: pad) }
        else { move(finger, to: pad) }
    }

    public var fingerCount: Int { contacts.count }

    public func isHeld(_ pad: RushPad) -> Bool { contacts.values.contains { $0.pad == pad } }

    public mutating func takeJumpPress() -> Bool {
        defer { jumpEdges.removeAll(keepingCapacity: true); releasedJump = false }
        return releasedJump || !jumpEdges.isEmpty
    }

    public mutating func takeRushPress() -> Bool {
        defer { rushEdges.removeAll(keepingCapacity: true); releasedRush = false }
        return releasedRush || !rushEdges.isEmpty
    }

    public mutating func cancelAll() {
        contacts.removeAll(keepingCapacity: true)
        jumpEdges.removeAll(keepingCapacity: true)
        rushEdges.removeAll(keepingCapacity: true)
        releasedJump = false
        releasedRush = false
    }
}
