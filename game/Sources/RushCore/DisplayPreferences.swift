public enum LivingDepthIntensity: String, CaseIterable, Codable, Sendable {
    case off, subtle, active
}

public enum FrameRatePreference: String, CaseIterable, Codable, Sendable {
    case automatic, sixty, oneTwenty

    public var title: String {
        switch self {
        case .automatic: return "Automatic"
        case .sixty: return "60 FPS"
        case .oneTwenty: return "120 FPS"
        }
    }
}
