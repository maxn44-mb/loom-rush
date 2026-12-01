#if DEBUG
import SwiftUI
import RushCore

@MainActor
enum DepthLab {
    static let enabled = ["-qa", "-depth-lab"].allSatisfy(ProcessInfo.processInfo.arguments.contains)
    static let overlayEnabled = ["-qa", "-frame-overlay"].allSatisfy(ProcessInfo.processInfo.arguments.contains)

}

private struct FrameReadout: View {
    @ObservedObject private var monitor = FrameMonitor.shared
    var body: some View {
        Text(monitor.summary)
            .font(.system(size: 11, design: .monospaced)).foregroundStyle(.white)
            .padding(5).background(.black.opacity(0.8))
            .allowsHitTesting(false).accessibilityIdentifier("lab.performance")
    }
}

struct DepthLabOverlay: View {
    @State private var open = false
    @State private var plane: SceneryPlane = .structure
    @State private var solo = false
    @State private var travel = false
    @State private var multiplier = 1.0

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if DepthLab.enabled {
                Button(open ? "Close depth lab" : "Depth lab") { open.toggle() }
                    .buttonStyle(.borderedProminent).tint(.black.opacity(0.82)).foregroundStyle(.white)
                    .accessibilityIdentifier("lab.open")
            }
            if open || DepthLab.overlayEnabled { FrameReadout() }
            if open {
                ScrollView {
                    VStack(alignment: .leading, spacing: 7) {
                        Picker("Plane", selection: $plane) {
                            ForEach(SceneryPlane.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                        }.pickerStyle(.menu)
                        Toggle("Isolate plane", isOn: $solo)
                        slider("Plane travel", $multiplier, in: 0...2)
                        Toggle("Show travel limits", isOn: $travel)
                    }.padding(6)
                }.frame(maxWidth: 265, maxHeight: 300).background(.black.opacity(0.88))
            }
        }
        .font(.caption).buttonStyle(.bordered).tint(.mint)
        .padding(.leading, 10).padding(.top, 52)
        .onAppear { FrameMonitor.shared.isVisible = open || DepthLab.overlayEnabled }
        .onChange(of: open) { _, value in FrameMonitor.shared.isVisible = value || DepthLab.overlayEnabled }
        .onChange(of: plane) { _, value in
            SceneryDepthInspection.solo = solo ? value : nil
            SceneryDepthInspection.adjustedPlane = value
            // A newly selected plane starts at its authored travel.
            multiplier = 1
            SceneryDepthInspection.depthMultiplier = 1
        }
        .onChange(of: solo) { _, value in SceneryDepthInspection.solo = value ? plane : nil }
        .onChange(of: travel) { _, value in SceneryDepthInspection.showTravel = value }
        .onChange(of: multiplier) { _, value in
            SceneryDepthInspection.adjustedPlane = plane
            SceneryDepthInspection.depthMultiplier = value
        }
    }

    private func slider(_ label: String, _ value: Binding<Double>, in range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(label)  \(value.wrappedValue, specifier: "%.3f")").monospacedDigit()
            Slider(value: value, in: range).accessibilityLabel(label)
        }
    }
}
#endif
