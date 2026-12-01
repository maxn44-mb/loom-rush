// Run from the repository root with: swift ArtSource/check_audio.swift
import AVFoundation
import Foundation

enum AuditError: Error { case check(String) }
func check(_ condition: Bool, _ message: String) throws {
    if !condition { throw AuditError.check(message) }
}

let directory = URL(fileURLWithPath: "App/Media/Audio", isDirectory: true)
let scores = ["clockglass", "bell-overture", "last-bell", "bell-release", "last-window", "last-window-in-bloom", "returning-spark"]
let cues = ["jump", "land", "attack", "hurt", "defeat", "coin", "reward", "upgrade",
            "room", "boss", "victory", "death", "menu", "stomp", "rush", "rushReady", "parry",
            "bellAim", "bellSweep", "bellRing", "lampOne", "lampTwo", "lampThree", "tarnDrop", "windowCall", "dyerBell",
            "roostBell", "roostAnswer", "paneWorks", "paneRoyal", "paneRooftops", "paneClouds", "paneDungeons"]
let chamberCues = ["jump", "rush", "land", "attack", "hurt", "coin", "menu"].map { "cel_" + $0 }
let chamberScores = scores.map { "cel_" + $0 }
let chapterNames = ["royal", "rooftops", "clouds", "dungeons"].flatMap { ["journey-" + $0, "journey-" + $0 + "-guardian"] }
let compressedScores = Set(chamberScores + chapterNames + chapterNames.map { "cel_" + $0 })
let wavNames = Set(scores + cues + chamberCues)
let names = wavNames.union(compressedScores)
let contents = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
try check(Set(contents.filter { $0.pathExtension == "wav" }.map { $0.deletingPathExtension().lastPathComponent }) == wavNames,
          "WAV files and expected voices differ")
try check(Set(contents.filter { $0.pathExtension == "m4a" }.map { $0.deletingPathExtension().lastPathComponent }) == compressedScores,
          "Compressed score inventory differs")
var buffers: [String: AVAudioPCMBuffer] = [:]
var maxScorePeak: Float = 0
var maxCuePeak: Float = 0
for name in names.sorted() {
    let compressed = compressedScores.contains(name)
    let file = try AVAudioFile(forReading: directory.appendingPathComponent(name + (compressed ? ".m4a" : ".wav")))
    let score = scores.contains(name) || compressed
    let format = file.processingFormat
    try check(format.sampleRate == 22_050 && format.channelCount == (score ? 2 : 1), name + " format")
    guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(file.length)) else {
        throw AuditError.check(name + " buffer allocation")
    }
    try file.read(into: buffer)
    guard let samples = buffer.floatChannelData else { throw AuditError.check(name + " float data") }
    let count = Int(buffer.frameLength)
    var peak: Float = 0
    var energy: Double = 0
    for channel in 0..<Int(format.channelCount) {
        for i in 0..<count {
            let value = samples[channel][i]
            peak = max(peak, abs(value))
            energy += Double(value * value)
        }
        if score {
            try check(abs(samples[channel][count-1] - samples[channel][0]) < 0.02, name + " loop seam")
        }
    }
    let rms = sqrt(energy / Double(count * Int(format.channelCount)))
    try check(peak < 0.8 && rms > 0.004 && rms < 0.4, name + " dynamics")
    if score { maxScorePeak = max(peak, maxScorePeak) }
    else { maxCuePeak = max(peak, maxCuePeak) }
    buffers[name] = buffer
}
func rms(_ buffer: AVAudioPCMBuffer, start: Int, length: Int) -> Double {
    var energy = 0.0
    let samples = buffer.floatChannelData!
    for ch in 0..<Int(buffer.format.channelCount) {
        for i in start..<start + length { energy += pow(Double(samples[ch][i]), 2) }
    }
    return sqrt(energy / Double(length * Int(buffer.format.channelCount)))
}

func warningMargin(against loop: AVAudioPCMBuffer, cues: [String] = ["bellAim", "bellSweep", "bellRing"],
                   musicGain: Double = 0.11, attackFrames: Int = .max) -> Double {
    var accumulated = [0.0]
    let channels = Int(loop.format.channelCount)
    let samples = loop.floatChannelData!
    for i in 0..<Int(loop.frameLength) {
        var frameEnergy = 0.0
        for channel in 0..<channels { frameEnergy += pow(Double(samples[channel][i]), 2) }
        accumulated.append(accumulated[i] + frameEnergy / Double(channels))
    }
    var leastMargin = Double.infinity
    for name in cues {
        let cue = buffers[name]!
        let length = min(Int(cue.frameLength), attackFrames)
        var loudestMusic = 0.0
        for start in 0...Int(loop.frameLength) - length {
            let energy = accumulated[start + length] - accumulated[start]
            loudestMusic = max(loudestMusic, sqrt(energy / Double(length)))
        }
        let warningMargin = 20 * log10(rms(cue, start: 0, length: length) * 0.17 / (loudestMusic * musicGain))
        leastMargin = min(leastMargin, warningMargin)
    }
    return leastMargin
}

for prefix in ["", "cel_"] {
    let intro = buffers[prefix + "bell-overture"]!
    let loop = buffers[prefix + "last-bell"]!
    let release = buffers[prefix + "bell-release"]!
    for (part, duration) in [(intro, 2.60), (loop, 31.20), (release, 1.95)] {
        try check(abs(Double(part.frameLength) / 22_050 - duration) < 0.002, "Bellkeeper score timing")
    }
    let openingGain = 20 * log10(rms(intro, start: 42_000, length: 12_000) / rms(intro, start: 0, length: 12_000))
    try check(openingGain > 1.0, "Bellkeeper overture crescendo")
    let leastMargin = warningMargin(against: loop)
    try check(leastMargin > 1, "Bellkeeper warning audibility")
    print(String(format: "%@ suite 2.60 / 31.20 / 1.95 s. Overture rise %.2f dB. Quietest warning margin %.2f dB above loudest comparable music window.", prefix.isEmpty ? "Original" : "Chamber", openingGain, leastMargin))
}
for name in compressedScores.sorted() where name.hasSuffix("-guardian") {
    let margin = warningMargin(against: buffers[name]!)
    try check(margin > 1, name + " warning audibility")
    print(String(format: "%@ warning margin %.2f dB.", name, margin))
}
for name in ["last-window", "cel_last-window", "last-window-in-bloom", "cel_last-window-in-bloom"] {
    let margin = warningMargin(against: buffers[name]!, cues: ["paneWorks", "paneRoyal", "paneRooftops", "paneClouds", "paneDungeons"],
                               musicGain: 0.14, attackFrames: 1_985)
    try check(margin > 0, name + " glass landing attack audibility")
    print(String(format: "%@ glass attack margin %.2f dB.", name, margin))
}
let peakCeiling = maxScorePeak * 0.29 + maxCuePeak * 0.17 * 6
try check(peakCeiling < 0.94, "six-voice peak bound")

// Render a boss chord with six simultaneous transients through Apple's real
// mixer. Offline mode makes this test independent of the default output device.
let engine = AVAudioEngine()
let music = buffers["last-bell"]!
try engine.enableManualRenderingMode(.offline, format: music.format, maximumFrameCount: 512)
for name in ["last-bell", "boss", "victory", "hurt", "coin", "room", "jump"] {
    let buffer = buffers[name]!
    let node = AVAudioPlayerNode()
    engine.attach(node)
    engine.connect(node, to: engine.mainMixerNode, format: buffer.format)
    node.volume = name == "last-bell" ? 0.29 : 0.17
    node.scheduleBuffer(buffer)
}
try engine.start()
for case let node as AVAudioPlayerNode in engine.attachedNodes { node.play() }
let out = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: 512)!
var mixedPeak: Float = 0
var frames = 0
for _ in 0..<100 {
    let status = try engine.renderOffline(512, to: out)
    try check(status == .success, "offline rendering")
    frames += Int(out.frameLength)
    for ch in 0..<Int(out.format.channelCount) {
        for i in 0..<Int(out.frameLength) { mixedPeak = max(mixedPeak, abs(out.floatChannelData![ch][i])) }
    }
}
engine.stop()
try check(frames == 51_200 && mixedPeak > 0.1 && mixedPeak < 0.94, "mixed stress output")
print(String(format: "Decoded %d audio files. Rendered %d stereo frames. Measured peak %.3f, absolute six-cue ceiling %.3f.", names.count, frames, mixedPeak, peakCeiling))
