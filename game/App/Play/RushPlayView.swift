import SwiftUI
import SpriteKit
import GameController
import RushCore

struct RushControls: Equatable {
    var size: CGFloat = 1
    var verticalOffset: CGFloat = 0
    var horizontalOffset: CGFloat = 0
    var opacity: CGFloat = 0.72
    var reducedMotion = false
    var reducedFlashes = false
    var screenShake = true
    var livingDepth = LivingDepthIntensity.subtle
    var frameRate = FrameRatePreference.automatic
    var dress = LoomDress()
    var homePilot = Pilot.wick
    var paperFinish = false
}

struct RushPlayView: UIViewRepresentable {
    @EnvironmentObject private var cabinet: Cabinet
    let game: GameWorld
    let isRunning: Bool
    let controls: RushControls
    let onTick: ([GameEvent]) -> Void
    let onPause: () -> Void
    var castle: CastlePresentation?
    var opening: CastleOpeningPlayback?
    var objects: [CastleObjectAction] = []
    var onInspect: (() -> Void)?
    var farewellComplete = false
    var onGatherSpark: (() -> Void)?

    private var dressedControls: RushControls {
        var current = controls
        current.dress = cabinet.profile.dress
        current.homePilot = cabinet.selected
        current.paperFinish = cabinet.visualStyle == .inkAndCel && cabinet.profile.settings.paperFinish
        return current
    }

    func makeUIView(context: Context) -> RushPlayContainer {
        let host = RushPlayContainer()
        host.surface.bind(world: game, controls: dressedControls, running: isRunning, tick: onTick, pause: onPause,
                          castle: castle, opening: opening)
        host.surface.inspect = onInspect
        host.surface.configureFarewell(complete: farewellComplete, onGather: onGatherSpark)
        host.configureObjects(objects)
        return host
    }

    func updateUIView(_ host: RushPlayContainer, context: Context) {
        host.surface.bind(world: game, controls: dressedControls, running: isRunning, tick: onTick, pause: onPause,
                          castle: castle, opening: opening)
        host.surface.inspect = onInspect
        host.surface.configureFarewell(complete: farewellComplete, onGather: onGatherSpark)
        host.configureObjects(objects)
        host.positionKeys()
    }

    static func dismantleUIView(_ host: RushPlayContainer, coordinator: ()) { host.surface.detach() }
}

/// Real UIKit keys keep their accessibility and hit-test frames in the same
/// coordinate space. SpriteKit draws its smaller symbols independently.
final class RushPlayContainer: UIView {
    let surface = RushSurface()
    var objectKeys: [String: CastleObjectKey] = [:]
    private var pads: [RushPad: RushTouchKey] = [:]
    private let band = RushTouchBand()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        addSubview(surface)
        surface.accessibilityElementsHidden = true
        band.surface = surface
        band.isMultipleTouchEnabled = true
        band.accessibilityIdentifier = "rush.control.band"
        band.accessibilityContainerType = .semanticGroup
        addSubview(band)
        for pad in RushPad.allCases {
            let key = RushTouchKey()
            key.surface = surface; key.pad = pad
            key.isAccessibilityElement = true; key.accessibilityTraits = .button
            let name: String
            switch pad {
            case .left: name = "left"
            case .right: name = "right"
            case .jump: name = "jump"
            case .rush: name = "rush"
            }
            key.accessibilityIdentifier = "rush.control." + name
            switch pad {
            case .jump: key.accessibilityLabel = "Jump"
            case .rush:
                key.accessibilityLabel = "Rush"
                key.accessibilityHint = "Burst forward through enemies and reflect shots."
            case .left, .right: key.accessibilityLabel = "Move " + name
            }
            key.isMultipleTouchEnabled = true
            key.isExclusiveTouch = false
            band.addSubview(key); pads[pad] = key
        }
        let readingOrder: [RushPad] = [.left, .right, .rush, .jump]
        band.accessibilityElements = readingOrder.compactMap { pads[$0] }
        #if DEBUG
        if RushSurface.inspectViewport && ProcessInfo.processInfo.arguments.contains("-inspect-touch-band") {
            // XCTest computes multi-finger gestures inside a single accessibility
            // element. Group the labels for this audit. Physical hits and layout
            // still use the same responder as an ordinary launch.
            band.isAccessibilityElement = true
            band.accessibilityLabel = "Touch controls"
            band.accessibilityElements = []
        }
        #endif
        accessibilityElements = [band]
    }

    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    override func layoutSubviews() {
        super.layoutSubviews()
        surface.frame = bounds
        positionKeys()
    }
    func positionKeys() {
        let rects = surface.controlRects()
        let active = !rects.isEmpty
        if active && band.superview == nil {
            addSubview(band)
            accessibilityElements = (accessibilityElements ?? []) + [band]
        } else if !active && band.superview != nil {
            accessibilityElements = accessibilityElements?.filter { ($0 as? UIView) !== band }
            band.removeFromSuperview()
        }
        band.isHidden = !active
        band.accessibilityElementsHidden = !active
        if active {
            band.frame = rects.values.reduce(CGRect.null) { $0.union($1) }
        }
        for (pad, key) in pads {
            key.isHidden = rects[pad] == nil
            key.isAccessibilityElement = rects[pad] != nil && !band.isAccessibilityElement
            if let rect = rects[pad] {
                key.frame = rect.offsetBy(dx: -band.frame.minX, dy: -band.frame.minY)
            }
        }
        positionObjects()
    }
    #if DEBUG
    func measuredTargets() -> [[String: Any]] {
        let visual = surface.thumbLayout.faces
        return pads.compactMap { action, key in
            guard !band.isHidden, !key.isHidden else { return nil }
            let r = surface.convert(key.bounds, from: key)
            let center = key.convert(CGPoint(x: key.bounds.midX, y: key.bounds.midY), to: window)
            let hit = window?.hitTest(center, with: nil)
            let art = visual[action] ?? .zero
            return ["action": String(describing: action), "bounds": [r.minX, r.minY, r.width, r.height],
                    "visualBounds": [art.minX, art.minY, art.width, art.height],
                    "receivesTouch": (hit === band && surface.thumbLayout.pad(at: CGPoint(x: r.midX, y: r.midY)) == action) || hit === key]
        }
    }
    #endif

}

/// One native responder receives every finger on the control deck, including
/// movements that cross a key boundary. The child buttons are VoiceOver targets.
private final class RushTouchBand: UIView {
    weak var surface: RushSurface?
    #if DEBUG
    override var accessibilityValue: String? {
        get { isAccessibilityElement ? surface?.viewportInspection : super.accessibilityValue }
        set { super.accessibilityValue = newValue }
    }
    #endif
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let view = super.hitTest(point, with: event) else { return nil }
        return UIAccessibility.isVoiceOverRunning ? view : self
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { surface?.touchesBegan(touches, with: event) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { surface?.touchesMoved(touches, with: event) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { surface?.touchesEnded(touches, with: event) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { surface?.touchesCancelled(touches, with: event) }
}

private final class RushTouchKey: UIButton {
    weak var surface: RushSurface?
    var pad: RushPad = .jump
    override var accessibilityValue: String? {
        get {
            #if DEBUG
            if pad == .jump, let sample = surface?.viewportInspection { return sample }
            #endif
            return pad == .rush ? surface?.rushAccessibilityValue : super.accessibilityValue
        }
        set { super.accessibilityValue = newValue }
    }
    override func accessibilityActivate() -> Bool {
        surface?.activate(pad)
        return true
    }
}

/// Touch ownership is per finger. Sliding between directions changes the axis,
/// and lifting one of two fingers on a pad leaves the remaining touch active.
final class RushSurface: SKView {
    private(set) var settings = RushControls()
    private(set) var running = false
    private var showingOpening = false
    private var showingBellSequence = false
    private var heldThroughBell: Set<UIKeyboardHIDUsage> = []
    private var contacts = PadContacts<ObjectIdentifier>()
    private var keys: Set<UIKeyboardHIDUsage> = []
    private var accessibilityHold: [RushPad: CFTimeInterval] = [:]
    private var pendingJump = false
    private var pendingRush = false
    private var lastPadJump = false
    private var lastPadRush = false
    private var heldPauseKeys: Set<UIKeyboardHIDUsage> = []
    private static weak var menuOwner: RushSurface?
    private var menuButton: GCControllerButtonInput?
    private var menuGeneration = 0
    private var menuHeld = false
    private var blockedUntilPadReleased = false
    private var controller: GCController?
    private var usingController = false
    private var controllerInputHeld = false
    private var lastLayoutSize = CGSize.zero
    private var interrupted = false
    private var controllerRevision = 0
    private static let controllerQueue = DispatchQueue(label: "games.lumenworks.controllers", qos: .userInitiated)
    var tick: ([GameEvent]) -> Void = { _ in }
    var pause: () -> Void = {}
    var inspect: (() -> Void)?
    var gatherSpark: (() -> Void)?
    private var inspectHeld = false
    private var stage: RushStage? { scene as? RushStage }
    #if DEBUG
    static let inspectViewport = ["-qa", "-inspect-viewport"].allSatisfy {
        ProcessInfo.processInfo.arguments.contains($0)
    }
    private var leftSamples = 0, rightSamples = 0
    private var jumpRequests = 0, rushRequests = 0
    private var maxFingers = 0, playedTwoHandChord = false

    private func measureFingers() {
        guard Self.inspectViewport else { return }
        maxFingers = max(maxFingers, contacts.fingerCount)
        let moving = contacts.isHeld(.left) || contacts.isHeld(.right)
        let acting = contacts.isHeld(.rush) || contacts.isHeld(.jump)
        if moving && acting { playedTwoHandChord = true }
    }

    var viewportInspection: String? {
        guard Self.inspectViewport, let stage else { return nil }
        var report = stage.geometryReport(in: self)
        report["artStyle"] = RoomSprites.shared.style.rawValue
        report["input"] = ["left": leftSamples, "right": rightSamples, "jumps": jumpRequests,
                           "rushes": rushRequests, "fingers": contacts.fingerCount,
                           "peakFingers": maxFingers, "twoHands": playedTwoHandChord] as [String:Any]
        guard let data = try? JSONSerialization.data(withJSONObject: report) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    #endif
    var rushAccessibilityValue: String? {
        guard let stage else { return nil }
        return stage.world.rushReadyFraction >= 1 ? "Ready" : "Recharging"
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        isMultipleTouchEnabled = true
        isOpaque = true
        ignoresSiblingOrder = true
        allowsTransparency = false
        backgroundColor = UIColor(red: 0.035, green: 0.085, blue: 0.09, alpha: 1)
        isAccessibilityElement = false
        NotificationCenter.default.addObserver(self, selector: #selector(interruptInput),
                                               name: UIApplication.willResignActiveNotification, object: nil)
        for name in [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect,
                     .GCControllerDidBecomeCurrent, .GCControllerDidStopBeingCurrent,
                     UIApplication.didBecomeActiveNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(controllerChanged(_:)), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(updateTouchLayout),
                                               name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
        for name in [Notification.Name.NSProcessInfoPowerStateDidChange,
                     ProcessInfo.thermalStateDidChangeNotification,
                     UIAccessibility.reduceMotionStatusDidChangeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(renderConditionsChanged),
                                                   name: name, object: nil)
        }
        refreshController()
    }

    @objc private func updateTouchLayout() {
        contacts.cancelAll()
        accessibilityHold.removeAll()
        (superview as? RushPlayContainer)?.positionKeys()
        setNeedsLayout()
    }

    private func useController(_ value: Bool) {
        guard usingController != value else { return }
        usingController = value
        updateTouchLayout()
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    // The first GCController.current lookup can load an entire framework.
    // Discover asynchronously on attachment and notifications, outside the frame loop.
    @objc nonisolated private func controllerChanged(_ note: Notification) {
        let name = note.name
        let device = note.object as? GCController
        Task { @MainActor [weak self] in
            guard let self else { return }
            if name == .GCControllerDidDisconnect, self.controller === device {
                self.selectController(nil)
            } else if name == .GCControllerDidBecomeCurrent, let device {
                self.selectController(device)
            }
            if name == UIApplication.didBecomeActiveNotification {
                self.interrupted = false
                self.menuHeld = self.menuButton?.isPressed ?? false
                self.refreshFrameRate()
            }
            self.refreshController()
        }
    }

    private func refreshController() {
        controllerRevision &+= 1
        let revision = controllerRevision
        Self.controllerQueue.async { [weak self] in
            let connected = GCController.controllers()
            let current = GCController.current
            let selected = current.flatMap { active in connected.first { $0 === active } } ?? connected.first
            DispatchQueue.main.async { [weak self] in
                guard let self, self.controllerRevision == revision else { return }
                self.selectController(selected)
            }
        }
    }

    private func selectController(_ next: GCController?) {
        guard controller !== next else { return }
        controller = next
        controllerInputHeld = false
        useController(false)
        lastPadJump = false
        lastPadRush = false
        inspectHeld = false
        blockedUntilPadReleased = true
        bindMenuButton()
    }

    private var canTogglePause: Bool {
        stage?.world.phase == .playing && window?.windowScene?.activationState == .foregroundActive
    }

    // The menu key is an event source even while the SpriteKit clock is stopped.
    // A view being dismantled must never remove the replacement view's handler.
    private func bindMenuButton() {
        guard window != nil, stage != nil,
              let button = controller?.extendedGamepad?.buttonMenu ?? controller?.microGamepad?.buttonMenu else {
            unbindMenuButton()
            return
        }
        if Self.menuOwner === self && menuButton === button { return }
        Self.menuOwner?.unbindMenuButton()
        Self.menuOwner = self
        menuButton = button
        menuHeld = button.isPressed
        menuGeneration &+= 1
        let generation = menuGeneration
        button.pressedChangedHandler = { [weak self] _, _, pressed in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.menuGeneration == generation, Self.menuOwner === self else { return }
                let edge = pressed && !self.menuHeld
                self.menuHeld = pressed
                if edge && self.canTogglePause { self.pause() }
            }
        }
    }

    private func unbindMenuButton() {
        menuGeneration &+= 1
        if Self.menuOwner === self {
            menuButton?.pressedChangedHandler = nil
            Self.menuOwner = nil
        }
        menuButton = nil
        menuHeld = false
    }

    func bind(world: GameWorld, controls: RushControls, running: Bool, tick: @escaping ([GameEvent]) -> Void, pause: @escaping () -> Void,
              castle: CastlePresentation?, opening: CastleOpeningPlayback?) {
        self.tick = tick
        self.pause = pause
        let fresh = stage?.world !== world
        let layoutChanged = settings != controls
        settings = controls
        if fresh {
            clearInput()
            let newScene = RushStage(world: world, size: CGSize(width: max(1, bounds.width), height: max(1, bounds.height)))
            newScene.surface = self
            presentScene(newScene)
        }
        let runStateChanged = fresh || self.running != running
        let openingChanged = showingOpening != (opening != nil)
        showingOpening = opening != nil
        stage?.configureCastle(castle, opening: opening)
        if runStateChanged || openingChanged {
            self.running = running
            clearInput()
            stage?.resetClock()
            stage?.showHandControls(running && !world.bellSequenceActive)
            stage?.isPaused = !running && world.phase != .defeated
            isPaused = false
            if world.phase == .playing, window != nil { becomeFirstResponder() }
        }
        if runStateChanged || openingChanged || layoutChanged { refreshFrameRate() }
        if fresh { bindMenuButton() }
        syncBellSequence()
        if runStateChanged || layoutChanged || openingChanged { setNeedsLayout() }
    }

    func detach() {
        clearInput()
        running = false
        isPaused = true
        heldPauseKeys.removeAll()
        unbindMenuButton()
        presentScene(nil)
    }

    func configureFarewell(complete: Bool, onGather: (() -> Void)?) {
        gatherSpark = onGather
        guard let stage, stage.world.phase == .defeated else { return }
        if complete { stage.completeFarewell() }
        stage.isPaused = complete
        refreshFrameRate()
    }

    override var canBecomeFirstResponder: Bool { true }

    @objc nonisolated private func renderConditionsChanged() {
        Task { @MainActor [weak self] in self?.refreshFrameRate() }
    }

    private func refreshFrameRate() {
        guard let windowScene = window?.windowScene else { return }
        let animating = stage?.world.phase == .defeated && stage?.isPaused == false
        let active = !interrupted && windowScene.activationState == .foregroundActive && (running || animating)
        let process = ProcessInfo.processInfo
        let target = RefreshPolicy.target(maximum: windowScene.screen.maximumFramesPerSecond,
                                          preference: settings.frameRate, active: active,
                                          lowPower: process.isLowPowerModeEnabled, thermal: process.thermalState)
        if preferredFramesPerSecond != target { preferredFramesPerSecond = target }

    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else {
            clearInput()
            heldPauseKeys.removeAll()
            unbindMenuButton()
            return
        }
        bindMenuButton()
        refreshFrameRate()
        if stage?.world.phase == .playing { becomeFirstResponder() }
        stage?.resetClock()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    // SwiftUI may extend this surface beneath the window's safe area. Use
    // the actual intersection so rocker and action targets stay reachable.
    var touchSafeBounds: CGRect {
        let local = bounds.inset(by: safeAreaInsets)
        guard let window else { return local }
        let windowSafe = convert(window.safeAreaLayoutGuide.layoutFrame, from: window)
        let clipped = local.intersection(windowSafe)
        return clipped.isEmpty ? local : clipped
    }

    var thumbLayout: ThumbLayout {
        ThumbLayout(bounds: bounds, safe: touchSafeBounds, settings: settings)
    }

    private var showsControls: Bool { !usingController || UIAccessibility.isVoiceOverRunning }

    func controlRects() -> [RushPad: CGRect] {
        acceptsTouch && showsControls ? thumbLayout.zones : [:]
    }

    func syncBellSequence() {
        let active = stage?.world.bellSequenceActive == true
        guard active != showingBellSequence else { return }
        showingBellSequence = active
        if active { heldThroughBell.formUnion(keys) }
        clearInput(resetSimulation: false)
        stage?.showHandControls(running && !active)
        (superview as? RushPlayContainer)?.positionKeys()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 1, bounds.height > 1 else { return }
        refreshFrameRate()
        if lastLayoutSize != bounds.size {
            // UIKit may transfer an open display to a new window while a
            // finger is still down on the old one.
            if lastLayoutSize != .zero { clearInput() }
            lastLayoutSize = bounds.size
        }
        let layout = thumbLayout
        stage?.resize(to: bounds.size, rects: showsControls ? layout.faces : [:],
                      groundClearance: layout.groundClearance)
        (superview as? RushPlayContainer)?.positionKeys()
    }

    func activate(_ pad: RushPad) {
        guard acceptsTouch else { return }
        accessibilityHold[pad] = CACurrentMediaTime() + 0.26
        if pad == .jump { pendingJump = true }
        if pad == .rush { pendingRush = true }
    }

    private var acceptsTouch: Bool { running && !showingOpening && !showingBellSequence && stage?.world.phase == .playing }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard acceptsTouch else { return }
        if !isFirstResponder { becomeFirstResponder() }
        useController(false)
        let layout = thumbLayout
        for touch in touches {
            contacts.begin(ObjectIdentifier(touch), on: layout.pad(at: touch.location(in: self)))
        }
        #if DEBUG
        measureFingers()
        #endif
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard acceptsTouch else { return }
        let layout = thumbLayout
        for touch in touches {
            contacts.move(ObjectIdentifier(touch), to: layout.pad(at: touch.location(in: self)))
        }
        #if DEBUG
        measureFingers()
        #endif
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { contacts.end(ObjectIdentifier(touch)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { contacts.cancel(ObjectIdentifier(touch)) }
    }

    private let jumpKeys: Set<UIKeyboardHIDUsage> = [.keyboardSpacebar, .keyboardW, .keyboardUpArrow]
    private let rushKeys: Set<UIKeyboardHIDUsage> = [.keyboardX, .keyboardLeftShift, .keyboardRightShift]
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var remainder = Set<UIPress>()
        for press in presses {
            guard let code = press.key?.keyCode else { remainder.insert(press); continue }
            if code == .keyboardEscape && canTogglePause {
                let first = heldPauseKeys.isEmpty
                heldPauseKeys.insert(code)
                if first { pause() }
                continue
            }
            if showingBellSequence && (jumpKeys.contains(code) || rushKeys.contains(code) ||
                    [.keyboardLeftArrow, .keyboardRightArrow, .keyboardA, .keyboardD].contains(code)) {
                heldThroughBell.insert(code)
                continue
            }
            guard !heldThroughBell.contains(code) else { continue }
            guard running, !showingOpening else { remainder.insert(press); continue }
            if code == .keyboardE, let inspect {
                if keys.insert(code).inserted { inspect() }
            } else if jumpKeys.contains(code) {
                if keys.insert(code).inserted { pendingJump = true }
            } else if rushKeys.contains(code) {
                if keys.insert(code).inserted { pendingRush = true }
            } else if [.keyboardLeftArrow, .keyboardRightArrow, .keyboardA, .keyboardD].contains(code) {
                keys.insert(code)
            } else { remainder.insert(press) }
        }
        if !remainder.isEmpty { super.pressesBegan(remainder, with: event) }
    }
    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses { if let code = press.key?.keyCode { keys.remove(code); heldThroughBell.remove(code); heldPauseKeys.remove(code) } }
        super.pressesEnded(presses, with: event)
    }
    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses { if let code = press.key?.keyCode { keys.remove(code); heldThroughBell.remove(code); heldPauseKeys.remove(code) } }
        super.pressesCancelled(presses, with: event)
    }

    @objc private func interruptInput() {
        interrupted = true
        heldThroughBell.removeAll()
        refreshFrameRate()
        heldPauseKeys.removeAll()
        clearInput()
        stage?.resetClock()
    }

    private func clearInput(resetSimulation: Bool = true) {
        contacts.cancelAll()
        accessibilityHold.removeAll()
        keys.removeAll()
        pendingJump = false
        pendingRush = false
        lastPadJump = false
        lastPadRush = false
        inspectHeld = false
        blockedUntilPadReleased = true
        if resetSimulation { stage?.world.cancelInput() }
    }

    func readInput() -> GameInput {
        guard acceptsTouch else { return GameInput() }
        let now = CACurrentMediaTime()
        func held(_ pad: RushPad) -> Bool { contacts.isHeld(pad) || (accessibilityHold[pad] ?? 0) > now }
        let left = held(.left) || keys.contains(.keyboardA) || keys.contains(.keyboardLeftArrow)
        let right = held(.right) || keys.contains(.keyboardD) || keys.contains(.keyboardRightArrow)
        let touchAxis = (right ? 1.0 : 0) - (left ? 1.0 : 0)
        var axis = 0.0, jump = false, rush = false, menu = false
        if let controller {
            if let pad = controller.extendedGamepad {
                let examining = pad.buttonY.isPressed
                if examining && !inspectHeld && !blockedUntilPadReleased, let inspect {
                    DispatchQueue.main.async(execute: inspect)
                }
                inspectHeld = examining
                let stick = Double(pad.leftThumbstick.xAxis.value)
                let digital = Double(pad.dpad.xAxis.value)
                axis = abs(digital) > 0.2 ? digital : stick
                jump = pad.buttonA.isPressed
                rush = pad.buttonX.isPressed
                menu = pad.buttonMenu.isPressed
            } else if let pad = controller.microGamepad {
                axis = Double(pad.dpad.xAxis.value)
                jump = pad.buttonA.isPressed
                rush = pad.buttonX.isPressed
                menu = pad.buttonMenu.isPressed
            }
        }
        if blockedUntilPadReleased {
            if abs(axis) < 0.18 && !jump && !rush && !menu { blockedUntilPadReleased = false }
            axis = 0; jump = false; rush = false
        }
        let controllerActive = abs(axis) >= 0.18 || jump || rush || menu
        if controllerActive && !controllerInputHeld { useController(true) }
        controllerInputHeld = controllerActive
        let touchPressed = contacts.takeJumpPress()
        let down = touchPressed || pendingJump || (jump && !lastPadJump)
        let touchRushed = contacts.takeRushPress()
        let rushPressed = touchRushed || pendingRush || (rush && !lastPadRush)
        pendingJump = false
        pendingRush = false
        lastPadJump = jump
        lastPadRush = rush
        let input = GameInput(move: left || right ? touchAxis : (abs(axis) >= 0.18 ? axis : 0),
                              jumpHeld: jump || held(.jump) || !keys.isDisjoint(with: jumpKeys),
                              jumpPressed: down, rushPressed: rushPressed)
        #if DEBUG
        if Self.inspectViewport {
            if input.move < -0.1 { leftSamples += 1 }
            if input.move > 0.1 { rightSamples += 1 }
            if input.jumpPressed { jumpRequests += 1 }
            if input.rushPressed { rushRequests += 1 }
        }
        #endif
        return input
    }
}
