import SwiftUI
import RushCore

struct CastleReading: View {
    let object: CastleObject
    let restoration: CastleRestoration
    let window: FireflyWindow
    let chapter: JourneyWorld
    private var landing: FireflyWindow { window.landing(in: chapter) }
    let close: () -> Void

    private enum Signal { case quiet, once, twice, answered }
    @State private var signal = Signal.quiet
    @State private var inspectedChapter: JourneyWorld?
    @Environment(\.scenePhase) private var scenePhase
    private let ink = Color(uiColor: UIColor(rrHex: 0x293a3b))
    private let umber = Color(uiColor: UIColor(rrHex: 0x6e4936))

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.33).ignoresSafeArea()
                ViewThatFits(in: .vertical) {
                    sheet.fixedSize(horizontal: false, vertical: true)
                    ScrollView { sheet }.scrollBounceBehavior(.basedOnSize)
                }
                .frame(maxWidth: min(395, max(1, geo.size.width - 32)))
                .padding(.vertical, 10)
            }
        }
        .accessibilityAddTraits(.isModal)
        .task(id: signal) {
            guard signal == .twice else { return }
            do { try await Task.sleep(for: .milliseconds(820)) } catch { return }
            guard scenePhase == .active else { return }
            RushAudio.shared.play(.roostAnswer)
            signal = .answered
            UIAccessibility.post(notification: .announcement, argument: "A smaller bell answers from downstairs.")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { signal = .quiet }
        }
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 10) {
                if object == .roseWindow {
                    WindowSeal(leaves: window.litLeaves)
                } else if object == .nest || object == .memoryBell && restoration.contains(.bellflower) {
                    WorksSprite(object == .nest ? "castle_nest" : "castle_memorial")
                        .frame(width: 47, height: 51)
                } else {
                    Glyph(object.mark, umber, 26)
                }
                VStack(alignment: .leading, spacing: 4) {
                    WorksTitle(object.title, size: 20, color: ink).accessibilityAddTraits(.isHeader)
                    if object == .roseWindow {
                        Text(landing.rings == 3 ? "All three shrines are lit" : "Ring \(landing.rings + 1) · \(landing.litLeaves) of \(FireflyWindow.leafCount) leaves lit")
                            .font(WorksMetal.small).foregroundStyle(umber)
                            .accessibilityIdentifier("castle.window.progress")
                        if landing.rings > 0 && landing.rings < 3 {
                            let shrines = ["The left shrine is alight.", "The first two shrines are alight.", "All three shrines are alight."]
                            Text(shrines[landing.rings - 1]).font(WorksMetal.small).foregroundStyle(umber)
                        }
                    }
                }
            }
            Rectangle().fill(umber.opacity(0.4)).frame(height: 1)
            if object == .roseWindow { chapterGlass }
            Text(passage).font(WorksMetal.body)
                .fixedSize(horizontal: false, vertical: true)
            if signal == .answered {
                Text("A smaller bell answers from downstairs.").italic()
                    .font(WorksMetal.body).foregroundStyle(umber)
                    .accessibilityIdentifier("castle.bell.reply")
            }
            HStack(spacing: 10) {
                if object == .memoryBell && restoration.contains(.bellflower) {
                    Button {
                        RushAudio.shared.play(.roostBell)
                        signal = signal == .once ? .twice : .once
                    } label: {
                        if CelPrint.active {
                            HStack(spacing: 5) {
                                Glyph(.bell, umber, 17)
                                Text(signal == .once ? "Ring again" : "Ring the bell")
                            }.frame(minHeight: 44)
                        } else {
                            Label(signal == .once ? "Ring again" : "Ring the bell", systemImage: "bell.fill")
                                .frame(minHeight: 44)
                        }
                    }
                    .disabled(signal == .twice).accessibilityIdentifier("castle.bell.ring")
                }
                Spacer()
                Button("Close", action: close).frame(minHeight: 44)
                    .keyboardShortcut(.cancelAction).accessibilityIdentifier("castle.close")
            }
            .font(WorksMetal.body).foregroundStyle(umber).buttonStyle(CabinetPress())
        }
        .padding(.horizontal, 22).padding(.vertical, 15)
        .frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(ink)
        .background { GuidePaper(name: "guide_vellum", margin: 12) }
        .shadow(color: .black.opacity(0.4), radius: 5, y: 3)
    }

    private var chapterGlass: some View {
        let world = inspectedChapter ?? window.latestWorld
        let count = window.lights(in: world)
        let panes = count % FireflyWindow.leafCount
        let lit = count > 0 && panes == 0 ? FireflyWindow.leafCount : panes
        return HStack(spacing: 8) {
            chapterTurn(world, direction: -1)
            VStack(spacing: 2) {
                WorksTitle(world.title, size: 16, color: ink)
                    .accessibilityIdentifier("castle.window.chapter")
                Button {
                    RushAudio.shared.play(.glass(world))
                } label: {
                    HStack(spacing: 5) {
                        WorksSprite("chapter_glass_" + world.rawValue, frame: lit, count: 13)
                            .frame(width: 58, height: 62)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(count == 1 ? "1 light gathered" : "\(count) lights gathered")
                                .font(WorksMetal.small).foregroundStyle(umber)
                            Text("Sound the glass").font(WorksMetal.body).foregroundStyle(ink)
                        }
                    }
                }.buttonStyle(CabinetPress())
                    .accessibilityLabel("Sound the glass of " + world.title)
                    .accessibilityValue("\(count) lights gathered").accessibilityIdentifier("castle.window.listen")
            }
            .frame(maxWidth: .infinity)
            chapterTurn(world, direction: 1)
        }
    }

    private func chapterTurn(_ world: JourneyWorld, direction: Int) -> some View {
        let worlds = JourneyWorld.allCases
        let index = worlds.firstIndex(of: world) ?? 0
        let next = worlds[(index + direction + worlds.count) % worlds.count]
        return Button {
            inspectedChapter = next
        } label: {
            Glyph(.arrow, umber, 16)
                .rotationEffect(.degrees(direction < 0 ? 180 : 0))
                .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(CabinetPress())
        .accessibilityLabel("Inspect " + next.title)
        .accessibilityIdentifier(direction < 0 ? "castle.window.previous" : "castle.window.next")
    }

    private var passage: String {
        guard object == .roseWindow, window.rings > 0 else { return object.observation(in: restoration) }
        switch window.rings {
        case 1:
            return "The first shrine picks out a pencil note on the stairs. “Third step mended. You can stop hopping over it now. — Fern”"
        case 2:
            return "The second shrine reaches a shelf of mugs, turned upside down against the dust. A thimble sits among them, with a handle soldered on."
        default:
            return "Below the glass, the stairs are bright enough to count the coat pegs. At the very end, within a small moth’s reach, someone has cut Loom’s name into the wood."
        }
    }
}

private struct WindowSeal: View {
    let leaves: Int

    var body: some View {
        ZStack {
            Circle().fill(WorksMetal.shadow)
            Circle().strokeBorder(WorksMetal.brass.opacity(0.8), lineWidth: 1)
            Glyph(.moth, WorksMetal.brass, 15)
            ForEach(0..<FireflyWindow.leafCount, id: \.self) { i in
                let angle = Double(i) * 2 * .pi / Double(FireflyWindow.leafCount)
                Glyph(.leaf, i < leaves ? WorksMetal.brass : WorksMetal.seam, i < leaves ? 9 : 7)
                    .rotationEffect(.radians(angle - .pi / 4))
                    .offset(x: 19 * sin(angle), y: -19 * cos(angle))
            }
        }
        .frame(width: 54, height: 54).accessibilityHidden(true)
    }
}
