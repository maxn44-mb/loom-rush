import SwiftUI
import RushCore

/// The last dedication goes dark in the old hall and opens onto the next real landing.
struct WorldPassageView: View {
    @EnvironmentObject private var desk: Cabinet
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var systemStill
    let source: JourneyWorld
    @State private var elapsed = 0.0
    @State private var crossed = false

    private var destination: JourneyWorld? {
        JourneyWorld.allCases.first { $0.rooms.lowerBound > source.rooms.upperBound }
    }

    var body: some View {
        let still = systemStill || desk.profile.settings.reducedMotion
        let veil = eased(from: 0, to: 0.65) * (1 - eased(from: 2.8, to: 3.9))
        let printOpacity = eased(from: 0.25, to: 0.85) * (1 - eased(from: 2.65, to: 3.5))
        let crossing = eased(from: 0.8, to: 2.4)
        ZStack {
            Ink.night.opacity(veil).ignoresSafeArea()
            VStack(spacing: 12) {
                GeometryReader { box in
                    let w = box.size.width, h = box.size.height
                    if let destination {
                        Path { p in
                            p.move(to: CGPoint(x: 42, y: h * 0.53))
                            p.addQuadCurve(to: CGPoint(x: w - 42, y: h * 0.53),
                                           control: CGPoint(x: w / 2, y: h * 0.15))
                        }.stroke(WorksMetal.brass.opacity(0.65), style: StrokeStyle(lineWidth: 1, dash: [2, 4]))
                        WorksSprite("chapter_glass_" + source.rawValue, frame: 12, count: 13)
                            .frame(width: 57, height: 64).position(x: 31, y: h * 0.53)
                        WorksSprite("chapter_glass_" + destination.rawValue, frame: Int(crossing * 12), count: 13)
                            .frame(width: 57, height: 64).position(x: w - 31, y: h * 0.53)
                        let t = still ? 0.5 : crossing
                        DressedPilotDrawing(pilot: desk.selected, dress: desk.profile.dress,
                                           exposure: .flight(at: elapsed, still: still), classicFrame: 5)
                            .frame(width: 43, height: 45)
                            .position(x: 47 + (w - 94) * t, y: h * 0.48 - 23 * 4 * t * (1 - t))
                    } else {
                        WorksSprite("chapter_glass_" + source.rawValue, frame: 12, count: 13)
                            .frame(width: 78, height: h).position(x: w / 2, y: h / 2)
                    }
                }.frame(height: 80)
                WorksTitle(destination?.title ?? "The last lamp is lit", size: 29)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: 350)
            .opacity(printOpacity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isHeader)
        .accessibilityLabel(destination.map { "The three shrines are lit. Travelling to " + $0.title } ?? "The last three shrines are lit.")
        .accessibilityIdentifier("castle.worldPassage")
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            let clock = ContinuousClock()
            var last = clock.now
            while !Task.isCancelled, elapsed < 3.9 {
                do { try await Task.sleep(for: .milliseconds(33)) } catch { return }
                let now = clock.now
                let dt = last.duration(to: now).components
                last = now
                elapsed += Double(dt.seconds) + Double(dt.attoseconds) / 1e18
                if !crossed, elapsed >= 2.2 {
                    crossed = true
                    guard desk.crossWorldThreshold(from: source) else { return }
                    RushAudio.shared.play(.windowCall)
                }
            }
            if !Task.isCancelled { desk.finishWorldPassage() }
        }
    }

    private func eased(from start: Double, to end: Double) -> Double {
        let t = max(0, min(1, (elapsed - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }

}
