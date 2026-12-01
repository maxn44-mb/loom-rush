import os.signpost

/// The Points of Interest track can be compared with Time Profiler and GPU
/// tracks on a device. The interval covers app update work before SK rendering.
enum StageTrace {
    static let log = OSLog(subsystem: "games.lumenworks.roomrush", category: .pointsOfInterest)
}

#if DEBUG
import Combine
import Darwin
import RushCore
import SpriteKit

private func percentile(_ sorted: [Double], _ fraction: Double) -> Double {
    sorted[max(0, Int(ceil(Double(sorted.count) * fraction)) - 1)]
}

/// This estimates callback opportunities relative to the *request*. A lower
/// system-selected refresh rate can produce the same spacing as a missed frame.
private func missedOpportunities(interval: TimeInterval, requestedHz: Int) -> Int {
    max(0, Int((interval * Double(requestedHz)).rounded()) - 1)
}

@MainActor
final class FrameMonitor: ObservableObject {
    static let shared = FrameMonitor()
    var isVisible = ["-qa", "-frame-overlay"].allSatisfy(ProcessInfo.processInfo.arguments.contains) {
        didSet { if !isVisible { reset() } }
    }
    @Published private(set) var summary = "Waiting for active frames"
    private var last: TimeInterval?
    private var intervals = [Double]()
    private var elapsed = 0.0, work = 0.0
    private var missed = 0

    func reset() {
        last = nil
        clearWindow()
    }

    private func clearWindow() {
        intervals.removeAll(keepingCapacity: true)
        elapsed = 0
        work = 0
        missed = 0
    }

    func record(time: TimeInterval, workSeconds: Double, view: RushSurface, world: GameWorld, effects: SKNode) {
        defer { last = time }
        guard let last, time > last else { return }
        let interval = time - last
        intervals.append(interval * 1000)
        elapsed += interval
        work += workSeconds
        missed += missedOpportunities(interval: interval, requestedHz: view.preferredFramesPerSecond)
        guard elapsed >= 0.75 else { return }
        intervals.sort()
        let count = Double(intervals.count)
        summary = String(format: "%.1f FPS · %.2f ms · p95 %.2f ms\nUpdate %.2f ms · %d missed vs %d Hz\n%d foes · %d shots · %d effects",
                         count / elapsed, elapsed * 1000 / count, percentile(intervals, 0.95),
                         work * 1000 / count, missed, view.preferredFramesPerSecond,
                         world.enemies.count, world.shots.count, effects.children.count)
        clearWindow()
    }
}

/// An opt-in diagnostic. Interval endpoints use the actual monotonic arrival
/// time of SpriteKit callbacks. Work is time inside RushStage.update, before
/// SpriteKit and the compositor submit/present. Measurements exclude warmup.
@MainActor
final class FrameSample {
    static func requested() -> FrameSample? {
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-qa") && args.contains("-frame-sample") ? FrameSample() : nil
    }

    private var intervals = [Double](), work = [Double]()
    private var first: TimeInterval?, last: TimeInterval?, start: TimeInterval?
    private var lastSlowSample = -Double.infinity
    private var startBytes: UInt64 = 0, peakBytes: UInt64 = 0
    private var peakEnemies = 0, peakShots = 0, peakEffects = 0, peakCoins = 0
    private var missed = 0, intervalsOverBudget = 0
    private var minRequest = Int.max, maxRequest = 0

    init() {
        intervals.reserveCapacity(1024)
        work.reserveCapacity(1024)
    }

    func reset() {
        // A foreground/resume starts a new contiguous window.
        first = nil
        last = nil
        start = nil
        lastSlowSample = -.infinity
        intervals.removeAll(keepingCapacity: true)
        work.removeAll(keepingCapacity: true)
        missed = 0
        intervalsOverBudget = 0
        minRequest = .max
        maxRequest = 0
        peakEnemies = 0
        peakShots = 0
        peakEffects = 0
        peakCoins = 0
    }

    private func footprint() -> UInt64 {
        var info = task_vm_info_data_t()
        let capacity = MemoryLayout<task_vm_info_data_t>.stride / MemoryLayout<integer_t>.stride
        var count = mach_msg_type_number_t(capacity)
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) { fields in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), fields, &count)
            }
        }
        return status == KERN_SUCCESS ? info.phys_footprint : 0
    }

    func record(time: TimeInterval, workSeconds: TimeInterval, view: RushSurface,
                world: GameWorld, effects: SKNode) -> Bool {
        if first == nil { first = time }
        defer { last = time }
        guard let first, time - first >= 1.0, let last, time > last else { return false }
        if start == nil { start = last; startBytes = footprint(); peakBytes = startBytes }
        let interval = time - last
        let request = max(1, view.preferredFramesPerSecond)
        intervals.append(interval * 1000)
        work.append(workSeconds * 1000)
        missed += missedOpportunities(interval: interval, requestedHz: request)
        if interval * Double(request) > 1.5 { intervalsOverBudget += 1 }
        minRequest = min(request, minRequest)
        maxRequest = max(request, maxRequest)
        peakEnemies = max(peakEnemies, world.enemies.count)
        peakShots = max(peakShots, world.shots.count)
        peakCoins = max(peakCoins, world.coins.count)
        if time - lastSlowSample >= 0.25 {
            peakBytes = max(peakBytes, footprint())
            peakEffects = max(peakEffects, effects.children.count)
            lastSlowSample = time
        }
        guard let start, time - start >= 8.0 else { return false }

        func distribution(_ values: [Double]) -> [String: Double] {
            let sorted = values.sorted()
            return ["p50": percentile(sorted, 0.5), "p95": percentile(sorted, 0.95),
                    "p99": percentile(sorted, 0.99), "max": sorted.last!]
        }
        let endingBytes = footprint()
        let args = ProcessInfo.processInfo.arguments
        let metrics: [String: Any] = [
            "room": world.room.number, "biome": world.room.biome.rawValue, "build": "Debug",
            "appOS": ProcessInfo.processInfo.operatingSystemVersionString,
            "device": ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? UIDevice.current.model,
            "durationSeconds": time - start, "callbacks": intervals.count, "warmupSeconds": 1,
            "meanCallbacksPerSecond": Double(intervals.count) / (time - start),
            "requestedRefreshHz": request, "requestedHzRange": [minRequest, maxRequest],
            "displayMaximumHz": view.window?.windowScene?.screen.maximumFramesPerSecond ?? 0,
            "frameRatePreference": view.settings.frameRate.rawValue,
            "artStyle": RoomSprites.shared.style.rawValue,
            "estimatedMissedCallbacksVsRequestedRate": missed, "intervalsOver1_5RequestedPeriods": intervalsOverBudget,
            "lowPowerMode": ProcessInfo.processInfo.isLowPowerModeEnabled, "thermalState": ProcessInfo.processInfo.thermalState.rawValue,
            "livingDepthPreference": view.settings.livingDepth.rawValue, "reducedMotion": view.settings.reducedMotion,
            "parallaxSource": view.settings.reducedMotion || view.settings.livingDepth == .off ? "disabled" : "movement",
            "stressEncounter": args.contains("-stress-room"),
            "playfieldPoints": [Double(view.bounds.width), Double(view.bounds.height)],
            "geometry": (view.scene as? RushStage)?.geometryReport(in: view) ?? [:],
            "callbackIntervalsMs": distribution(intervals), "updateWorkMs": distribution(work),
            "intervalsOver33_4ms": intervals.filter { $0 > 33.4 }.count,
            "footprintMiB": ["start": Double(startBytes) / 1048576, "sampledPeak": Double(max(peakBytes, endingBytes)) / 1048576,
                             "end": Double(endingBytes) / 1048576],
            "peakCounts": ["enemies": peakEnemies, "shots": peakShots, "coins": peakCoins, "sampledEffectNodes": peakEffects]
        ]
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("FrameSample.json")
        do {
            let data = try JSONSerialization.data(withJSONObject: metrics, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: url, options: .atomic)
        } catch { NSLog("Loom Rush frame sample: %@", String(describing: error)) }
        return true
    }
}
#endif
