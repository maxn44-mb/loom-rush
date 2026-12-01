import AVFoundation
import UIKit
import RushCore

enum RushScore: Equatable, Sendable {
    case silent, home, homeRestored, workshop, bellEntrance, bellkeeper, bellRelease, farewell
    case chapter(JourneyWorld, guardian: Bool)

    static func route(_ world: JourneyWorld, guardian: Bool = false) -> Self {
        world == .works ? (guardian ? .bellkeeper : .workshop) : .chapter(world, guardian: guardian)
    }

    var isOneShot: Bool { self == .bellEntrance || self == .bellRelease || self == .farewell }
    var isBellScore: Bool {
        if case .chapter(_, guardian: true) = self { return true }
        return self == .bellEntrance || self == .bellkeeper || self == .bellRelease
    }

    var filename: String? {
        switch self {
        case .silent: return nil
        case .home: return "last-window"
        case .homeRestored: return "last-window-in-bloom"
        case .workshop: return "clockglass"
        case .bellEntrance: return "bell-overture"
        case .bellkeeper: return "last-bell"
        case .bellRelease: return "bell-release"
        case .farewell: return "returning-spark"
        case let .chapter(world, guardian): return "journey-" + world.rawValue + (guardian ? "-guardian" : "")
        }
    }
}

enum RushCue: String, CaseIterable, Sendable {
    case jump, land, attack, hurt, defeat, coin, reward, upgrade, room, boss, victory, death, menu, stomp
    case rush, rushReady, parry, bellAim, bellSweep, bellRing, lampOne, lampTwo, lampThree, tarnDrop, windowCall, dyerBell
    case roostBell, roostAnswer
    case paneWorks, paneRoyal, paneRooftops, paneClouds, paneDungeons

    static func glass(_ world: JourneyWorld) -> Self {
        switch world {
        case .works: .paneWorks
        case .royal: .paneRoyal
        case .rooftops: .paneRooftops
        case .clouds: .paneClouds
        case .dungeons: .paneDungeons
        }
    }

    var isGlass: Bool {
        switch self {
        case .paneWorks, .paneRoyal, .paneRooftops, .paneClouds, .paneDungeons: true
        default: false
        }
    }

    var priority: Int {
        switch self {
        case .boss, .victory, .death, .hurt, .parry, .bellAim, .bellSweep, .bellRing: return 3
        case .dyerBell, .roostBell, .roostAnswer, .reward, .upgrade, .room, .stomp, .rush, .lampOne, .lampTwo, .lampThree: return 2
        case .paneWorks, .paneRoyal, .paneRooftops, .paneClouds, .paneDungeons: return 2
        case .coin, .jump, .menu, .defeat, .rushReady: return 1
        case .attack, .land, .tarnDrop, .windowCall: return 0
        }
    }

    var retrigger: TimeInterval {
        switch self {
        case .attack: return 0.115
        case .coin: return 0.075
        case .defeat, .stomp: return 0.085
        case .land: return 0.12
        default: return 0.065
        }
    }
}

@MainActor
final class RushAudio: NSObject {
    static let shared = RushAudio()
    private let mixer = RushMixer()
    private var active = true
    private var interrupted = false
    private var hapticsEnabled = true
    private var lastTriggered: [RushCue: TimeInterval] = [:]
    private let smallImpact = UIImpactFeedbackGenerator(style: .light)
    private let bigImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notice = UINotificationFeedbackGenerator()
    private override init() {
        super.init()
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(interruption(_:)),
                           name: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance())
        center.addObserver(self, selector: #selector(resetMedia),
                           name: AVAudioSession.mediaServicesWereResetNotification, object: AVAudioSession.sharedInstance())
        center.addObserver(self, selector: #selector(routeChanged(_:)),
                           name: AVAudioSession.routeChangeNotification, object: AVAudioSession.sharedInstance())
        center.addObserver(self, selector: #selector(secondaryAudioChanged),
                           name: AVAudioSession.silenceSecondaryAudioHintNotification, object: AVAudioSession.sharedInstance())
    }


    func configure(music: Bool, effects: Bool, haptics: Bool, chamber: Bool = false) {
        hapticsEnabled = haptics
        mixer.submit { $0.configure(music: music, effects: effects, chamber: chamber) }
    }

    func setScore(_ score: RushScore, at position: TimeInterval? = nil) {
        mixer.submit { $0.setScore(score, at: position) }
    }

    func scoreOpening(at elapsed: Double) {
        mixer.submit { $0.scoreOpening(at: elapsed) }
    }

    func setActive(_ value: Bool) {
        active = value
        mixer.submit { $0.setActive(value) }
    }

    func lightRelay(number: Int) {
        switch number {
        case 1: play(.lampOne)
        case 2: play(.lampTwo)
        case 3: play(.lampThree)
        default: break
        }
    }

    // A rotated or reopened SpriteKit scene may redraw an earlier landing.
    // A numbered glass sounds once in this app session; auditions are separate.
    private var lastSoundedFirefly = 0
    #if DEBUG
    private(set) var glassLandings = 0
    #endif

    func landFirefly(_ ordinal: Int, from world: JourneyWorld) {
        guard ordinal > lastSoundedFirefly else { return }
        lastSoundedFirefly = ordinal
        #if DEBUG
        glassLandings += 1
        #endif
        play(.glass(world))
    }

    func play(_ cue: RushCue) {
        guard active, !interrupted else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if now - (lastTriggered[cue] ?? -.infinity) < cue.retrigger { return }
        lastTriggered[cue] = now
        if hapticsEnabled {
            switch cue {
            case .jump: smallImpact.impactOccurred(intensity: 0.29)
            case .rush: smallImpact.impactOccurred(intensity: 0.43)
            case .parry: bigImpact.impactOccurred(intensity: 0.76)
            case .stomp: bigImpact.impactOccurred(intensity: 0.62)
            case .hurt, .death: bigImpact.impactOccurred(intensity: 0.82)
            case .upgrade, .victory, .dyerBell: notice.notificationOccurred(.success)
            default: break
            }
        }
        mixer.submit { $0.play(cue, requestedAt: now) }
    }

    @objc nonisolated private func interruption(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        let options = AVAudioSession.InterruptionOptions(
            rawValue: note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
        let began = type == .began
        mixer.submit { $0.handleInterruption(began: began, mayResume: options.contains(.shouldResume)) }
        Task { @MainActor in interrupted = began }
    }

    @objc nonisolated private func resetMedia() {
        mixer.submit { $0.resetMedia() }
    }

    @objc nonisolated private func secondaryAudioChanged() {
        mixer.submit { $0.updateScore() }
    }

    @objc nonisolated private func routeChanged(_ note: Notification) {
        guard let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
        mixer.submit { $0.routeChanged() }
    }
}

/// Asset decoding, audio-session activation, and engine graph operations belong
/// to one serial queue. UIKit haptics remain on the main actor.
private final class RushMixer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "games.lumenworks.audio", qos: .userInitiated)
    func submit(_ action: @escaping @Sendable (RushMixer) -> Void) {
        queue.async { [self] in action(self) }
    }

    private lazy var session = AVAudioSession.sharedInstance()
    private var engine: AVAudioEngine?
    private var voices: [Voice] = []
    private var buffers: [RushCue: AVAudioPCMBuffer] = [:]
    private var scorePlayer: AVAudioPlayer?
    private var fadingScore: AVAudioPlayer?
    private var requestedPosition: TimeInterval?
    private var requestedScore = RushScore.silent
    private var loadedScore = RushScore.silent
    private var oneShotStarted = false
    private var duckGeneration = 0
    private var active = true
    private var interrupted = false
    private var sessionReady = false
    private var musicEnabled = true
    private var effectsEnabled = true
    private var chamberArrangement = false
    private var loadedChamber = false
    private struct Voice {
        let node: AVAudioPlayerNode
        var busyUntil: TimeInterval = 0
        var priority = 0
    }

    func configure(music: Bool, effects: Bool, chamber: Bool) {
        if chamberArrangement != chamber {
            chamberArrangement = chamber
            stopEffects()
            engine?.stop()
            engine = nil
            voices.removeAll()
            buffers.removeAll()
        }
        musicEnabled = music
        effectsEnabled = effects
        if !effects { stopEffects() }
        updateScore()
        if effects, active, !interrupted, engine == nil { _ = prepareEffects(start: false) }
        if !effects && !music { relinquishSession() }
    }

    func setScore(_ score: RushScore, at position: TimeInterval?) {
        if score != requestedScore {
            let resuming = requestedScore == .silent && score == loadedScore
            requestedPosition = position ?? (resuming ? requestedPosition : nil)
            if score != .silent && !resuming {
                oneShotStarted = false
                if score == loadedScore { requestedPosition = position ?? 0 }
            }
            if score == .farewell { stopEffects() }
        } else if let position {
            requestedPosition = position
        }
        requestedScore = score
        updateScore()
    }

    func scoreOpening(at elapsed: TimeInterval) {
        requestedScore = .home
        requestedPosition = max(0, elapsed)
        updateScore()
    }

    private var resumableScoreTime: TimeInterval? {
        guard let player = scorePlayer else { return nil }
        if loadedScore.isOneShot, oneShotStarted, !player.isPlaying,
           player.currentTime < 0.01 || player.currentTime >= player.duration - 0.005 { return nil }
        return player.currentTime
    }

    private func pauseMusic() {
        if loadedScore.isOneShot, let player = scorePlayer, player.isPlaying, player.currentTime < 0.01 {
            oneShotStarted = false
        }
        scorePlayer?.pause()
        fadingScore?.stop()
        fadingScore = nil
    }

    func setActive(_ value: Bool) {
        active = value
        if value {
            updateScore()
        } else {
            pauseMusic()
            stopEffects()
            relinquishSession()
        }
    }

    private func relinquishSession() {
        if sessionReady {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            sessionReady = false
        }
    }

    private func audioAvailable() -> Bool {
        guard active, !interrupted else { return false }
        if sessionReady { return true }
        do {
            // Ambient honors silent mode and permits the user's other audio to continue.
            try session.setCategory(.ambient, mode: .default)
            try session.setActive(true)
            sessionReady = true
            return true
        } catch { return false }
    }

    private func resource(_ name: String, ext: String = "wav") -> URL? {
        for directory in [nil, "Audio", "Media/Audio", "App/Media/Audio"] as [String?] {
            if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: directory) {
                return url
            }
        }
        return nil
    }

    func updateScore() {
        guard active, !interrupted, musicEnabled, let file = requestedScore.filename else {
            pauseMusic()
            return
        }
        guard audioAvailable() else { return }
        guard !session.secondaryAudioShouldBeSilencedHint else {
            pauseMusic()
            return
        }
        if loadedScore != requestedScore || loadedChamber != chamberArrangement || scorePlayer == nil {
            let arrangement = chamberArrangement ? resource("cel_" + file, ext: "m4a") : nil
            guard let url = arrangement ?? resource(file, ext: "m4a") ?? resource(file),
                  let player = try? AVAudioPlayer(contentsOf: url) else {
                pauseMusic()
                return
            }
            let last = scorePlayer
            if loadedScore == requestedScore && requestedPosition == nil { requestedPosition = resumableScoreTime }
            let wasHome = loadedScore == .home || loadedScore == .homeRestored
            let staysHome = requestedScore == .home || requestedScore == .homeRestored
            if wasHome && staysHome && requestedPosition == nil { player.currentTime = last?.currentTime ?? 0 }
            fadingScore?.stop()
            fadingScore = nil
            if let last, last.isPlaying {
                // Keep the tail alive until the new score has established its first note.
                fadingScore = last
                let fade = loadedScore.isBellScore || requestedScore.isBellScore ? 0.09 : 0.62
                last.setVolume(0, fadeDuration: fade)
                queue.asyncAfter(deadline: .now() + fade + 0.03) { [weak self, weak last] in
                    guard let self, let last, self.fadingScore === last else { return }
                    last.stop()
                    self.fadingScore = nil
                }
            }
            scorePlayer = player
            loadedScore = requestedScore
            loadedChamber = chamberArrangement
            player.numberOfLoops = requestedScore.isOneShot ? 0 : -1
            player.volume = 0
            player.prepareToPlay()
        }
        guard let player = scorePlayer else { return }
        let hasTimecode = requestedPosition != nil
        if let requestedPosition {
            player.currentTime = requestedScore.isOneShot ? min(player.duration, max(0, requestedPosition))
                : requestedPosition.truncatingRemainder(dividingBy: max(0.001, player.duration))
            self.requestedPosition = nil
        }
        if !player.isPlaying {
            if requestedScore.isOneShot {
                if oneShotStarted && !hasTimecode && (player.currentTime < 0.01 || player.currentTime >= player.duration - 0.005) { return }
                oneShotStarted = true
            }
            player.volume = 0
            player.play()
            player.setVolume(0.29, fadeDuration: requestedScore.isBellScore ? 0.045 : 0.72)
        }
    }

    private func prepareEffects(start: Bool = true) -> Bool {
        guard audioAvailable() else { return false }
        if engine == nil {
            let audio = AVAudioEngine()
            audio.isAutoShutdownEnabled = true
            for cue in RushCue.allCases {
                let chamberCue = chamberArrangement ? resource("cel_" + cue.rawValue) : nil
                guard let url = chamberCue ?? resource(cue.rawValue),
                      let file = try? AVAudioFile(forReading: url),
                      let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                   frameCapacity: AVAudioFrameCount(file.length)),
                      (try? file.read(into: buffer)) != nil else { continue }
                buffers[cue] = buffer
            }
            guard let format = buffers.values.first?.format else { return false }
            for _ in 0..<6 {
                let node = AVAudioPlayerNode()
                audio.attach(node)
                audio.connect(node, to: audio.mainMixerNode, format: format)
                voices.append(Voice(node: node))
            }
            // Even six simultaneous full-strength cues leave headroom for the score.
            audio.mainMixerNode.outputVolume = 0.17
            audio.prepare()
            engine = audio
        }
        guard let engine else { return false }
        if start && !engine.isRunning {
            do { try engine.start() } catch { return false }
        }
        return true
    }

    func play(_ cue: RushCue, requestedAt: TimeInterval) {
        guard active, !interrupted else { return }
        guard effectsEnabled, prepareEffects(), let buffer = buffers[cue] else { return }
        guard ProcessInfo.processInfo.systemUptime - requestedAt < 0.25 else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let free = voices.indices.first { voices[$0].busyUntil <= now }
        let replace = voices.indices.filter { voices[$0].priority < cue.priority }
            .min { voices[$0].priority < voices[$1].priority }
        guard let slot = free ?? replace else { return }
        let node = voices[slot].node
        node.stop()
        node.scheduleBuffer(buffer)
        node.play()
        voices[slot].busyUntil = now + Double(buffer.frameLength) / buffer.format.sampleRate
        voices[slot].priority = cue.priority
        let battleWarning = loadedScore.isBellScore && [.bellAim, .bellSweep, .bellRing].contains(cue)
        let glassLanding = cue.isGlass && (loadedScore == .home || loadedScore == .homeRestored)
        guard battleWarning || glassLanding, let player = scorePlayer, player.isPlaying else { return }
        duckGeneration += 1
        let generation = duckGeneration
        let hold = glassLanding ? 0.18 : Double(buffer.frameLength) / buffer.format.sampleRate
        player.setVolume(glassLanding ? 0.14 : 0.11, fadeDuration: 0.018)
        queue.asyncAfter(deadline: .now() + hold) { [weak self, weak player] in
            guard let self, let player, self.duckGeneration == generation,
                  self.scorePlayer === player, player.isPlaying else { return }
            player.setVolume(0.29, fadeDuration: 0.20)
        }
    }

    private func stopEffects() {
        for i in voices.indices {
            voices[i].node.stop()
            voices[i].busyUntil = 0
        }
        engine?.pause()
    }


    func handleInterruption(began: Bool, mayResume: Bool) {
        interrupted = began
        if began {
            sessionReady = false
            pauseMusic()
            stopEffects()
        } else if mayResume {
            updateScore()
        }
    }

    func resetMedia() {
        if requestedPosition == nil { requestedPosition = resumableScoreTime }
        sessionReady = false
        engine = nil
        voices.removeAll()
        buffers.removeAll()
        pauseMusic()
        loadedScore = .silent
        scorePlayer = nil
        updateScore()
    }

    func routeChanged() {
        stopEffects()
        updateScore()
    }
}
