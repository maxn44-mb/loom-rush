import SwiftUI
import RushCore

struct GuidePaper: View {
    let name: String
    let margin: CGFloat

    var body: some View {
        if let paper = WorksArt.cell(name) {
            Image(uiImage: paper).interpolation(CelPrint.sampling)
                .resizable(capInsets: EdgeInsets(top: margin, leading: margin, bottom: margin, trailing: margin))
                .accessibilityHidden(true)
        }
    }
}

struct CastleTriptych: View {
    var ink = WorksMetal.cream
    @Environment(\.verticalSizeClass) private var verticalClass
    private let names = ["Forgotten home", "Light returns", "Sanctuary"]

    var body: some View {
        VStack(spacing: 3) {
            WorksSprite("guide_home_lights")
                .aspectRatio(600.0 / 180.0, contentMode: .fit)
            HStack(spacing: 0) {
                ForEach(names, id: \.self) { name in
                    WorksTitle(name, size: verticalClass == .compact ? 10 : 12, color: ink)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: verticalClass == .compact ? 280 : 345)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Three illuminations of the same castle. A quiet, dark home. Lanterns and new shoots. Flowering vines beneath a bright stained-glass window.")
        .accessibilityIdentifier("guide.triptych")
    }
}

struct HallLessonRibbon: View {
    @EnvironmentObject private var desk: Cabinet
    let step: HallLesson
    let trialFitting: UpgradeID?
    let reducedMotion: Bool
    let action: () -> Void
    let fitting: (UpgradeID) -> Void
    let skip: () -> Void
    let settings: () -> Void

    var body: some View {
        ViewThatFits(in: .vertical) {
            parchment
            ScrollView { parchment }.frame(maxHeight: 188)
        }
        .frame(maxWidth: 425)
    }

    private var parchment: some View {
        VStack(spacing: 0) {
            if step == .hearth {
                CastleTriptych()
                    .padding(.top, 4)
                Text("Loom followed the last firefly in through the window. The others are still down in the lamp rooms.")
                    .font(WorksMetal.body).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack(spacing: 20) {
                    ribbonButton("Follow the light", .lamp, id: "lesson.begin", action: action)
                    skipButton
                    settingsButton
                }
                #if DEBUG
                ribbonButton("Testing lab", .book, id: "menu.testingLab") { desk.selectPage(.testingLab) }
                #endif
            } else {
                HStack(alignment: .center, spacing: 8) {
                    if step == .bench || step == .heart {
                        HStack(spacing: 1) {
                            ForEach(0..<4) { i in
                                Glyph(.heart, i == 3 && step == .bench ? WorksMetal.seam : WorksMetal.copper, 10)
                            }
                        }.accessibilityLabel(step == .bench ? "3 of 4 practice hearts" : "4 of 4 practice hearts")
                    } else {
                        demonstration
                    }
                    Text(prompt).font(WorksMetal.body).foregroundStyle(WorksMetal.cream)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("lesson.prompt")
                    if step != .threshold { skipButton }
                }
                if step == .heart {
                    ribbonButton("Ring the practice chime", .bell, id: "lesson.chime", action: action)
                } else if step == .bench {
                    HStack(spacing: 16) {
                        trialButton(.heartglass)
                        trialButton(.silkSpring)
                    }
                } else if step == .threshold {
                    HStack(spacing: 18) {
                        ribbonButton("Enter the rooms", .play, id: "lesson.enter", action: action)
                        ribbonButton("Stay home", .lamp, id: "lesson.home", action: skip)
                    }
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, step == .hearth ? 7 : 4)
        .background { GuidePaper(name: "guide_ribbon", margin: 11) }
        .foregroundStyle(WorksMetal.cream)
    }

    private var prompt: String {
        switch step {
        case .walk: "Use the left rocker to walk either way."
        case .jump: "Hold Jump to rise. Release early for a little hop."
        case .rush: "Face either way and tap Rush to dart through."
        case .target: "Approach the paper moth. Loom fires his needle when it’s close."
        case .pollen: "Walk toward the gold sparks. They fly to you when you’re near."
        case .heart: "A hit costs a heart. The last one ends the run. Try the chime."
        case .bench: "Room clear. At every second room, choose a fitting. Try one here."
        case .threshold:
            (trialFitting == .silkSpring ? "Try jumping again in midair. " : "Your hearts are mended. ") +
            "Fittings last one round. Banked sparks and discoveries stay home."
        default: ""
        }
    }

    @ViewBuilder private var demonstration: some View {
        if step == .target {
            WorksSprite("guide_target").frame(width: 32, height: 33)
        } else if step == .pollen {
            WorksSprite("prop_coin", count: 4).frame(width: 26, height: 26)
        } else {
            let movementInterval: Double? = desk.profile.settings.frameRate == .sixty ? 1 / 60.0 : nil
            let interval = step == .threshold ? 1.8 / 5.0 : movementInterval
            TimelineView(.animation(minimumInterval: interval, paused: reducedMotion)) { time in
                let t = reducedMotion ? 0.0 : time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.8) / 1.8
                let lift = step == .jump ? -7 * sin(.pi * t) : 0
                let x = step == .walk ? 5 * cos(t * 2 * .pi) : step == .rush ? (t < 0.35 ? t / 0.35 * 12 - 6 : 6) : 0
                WorksSprite("pilot_wick", frame: step == .jump || step == .rush ? 5 : Int(t * 5), count: 8)
                    .frame(width: 29, height: 29).scaleEffect(x: step == .walk && t < 0.5 ? -1 : 1, y: 1)
                    .offset(x: x, y: lift).frame(width: 38, height: 36)
            }.accessibilityHidden(true)
        }
    }

    private var settingsButton: some View {
        CastleSettingsButton(action: settings)
    }

    private var skipButton: some View {
        Button(action: skip) {
            Text("Skip").font(WorksMetal.small).foregroundStyle(WorksMetal.muted)
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress())
            .accessibilityLabel("Skip tutorial").accessibilityIdentifier("lesson.skip")
    }

    private func trialButton(_ part: UpgradeID) -> some View {
        Button { fitting(part) } label: {
            HStack(spacing: 2) {
                FittingSprite(item: part).frame(width: 26, height: 26)
                Text(part == .heartglass ? "Mend hearts" : "Air jump").font(WorksMetal.body)
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).accessibilityIdentifier("lesson.fit." + part.rawValue)
    }

    private func ribbonButton(_ title: String, _ mark: Mark, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Glyph(mark, WorksMetal.brass, 12)
                Text(title).font(WorksMetal.body)
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(CabinetPress()).accessibilityIdentifier(id)
    }
}
