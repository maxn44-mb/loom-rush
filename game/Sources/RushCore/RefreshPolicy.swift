import Foundation

#if canImport(Darwin)
public enum RefreshPolicy {
    /// A preference for the active display. SpriteKit and the OS negotiate the
    /// actual cadence and may slow down independently of these limits.
    public static func target(maximum: Int, preference: FrameRatePreference, active: Bool,
                              lowPower: Bool, thermal: ProcessInfo.ThermalState) -> Int {
        let display = max(1, maximum)
        guard active else { return min(10, display) }
        if thermal == .critical { return min(30, display) }
        if lowPower || thermal == .serious || preference == .sixty { return min(60, display) }
        if thermal == .fair && preference == .automatic { return min(80, display) }
        return min(120, display)
    }
}
#endif
