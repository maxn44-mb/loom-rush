/// Decorative displacement from the room entry in world coordinates. Using position keeps
/// an idle frame stationary and makes the result independent of input method and refresh rate.
public enum MovementParallax {
    public static func offset(player: Vec2, roomStart: Vec2) -> Vec2 {
        let displacement = player - roomStart
        return Vec2(min(1, max(-1, displacement.x / (Tuning.width * 0.5))),
                    min(1, max(-1, displacement.y / (Tuning.height * 0.5))))
    }
}
