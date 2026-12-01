import SwiftUI
import RushCore

@main
struct RoomRushApp: App {
    @StateObject private var cabinet = Cabinet()

    var body: some Scene {
        WindowGroup {
            DeskRoot().environmentObject(cabinet)
                .font(CelPrint.font(.body))
                .preferredColorScheme(.dark).statusBarHidden()
                .onAppear { cabinet.appeared() }
        }
    }
}

struct DeskRoot: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var desk: Cabinet

    var body: some View {
        let still = reduceMotion || desk.profile.settings.reducedMotion
        ZStack {
            Ink.night.ignoresSafeArea()
            if desk.inCastle {
                HomeDesk().id(desk.viewingID)
                    .accessibilityHidden(desk.page != .home || desk.notice != nil)
                    .allowsHitTesting(desk.page == .home && desk.notice == nil)
            }
            Group {
                switch desk.page {
                case .home: EmptyView()
                case .play: PlayDesk()
                case .settings: SettingsDesk()
                case .journal: JournalDesk(showRecords: desk.journalStartsAtRecords)
                case .pilots: PilotsDesk()
                case .daily: DailyDesk()
                #if DEBUG
                case .testingLab: TestingLabDesk()
                #endif
                case .summary: SummaryDesk()
                }
            }
            .accessibilityHidden(desk.notice != nil)
            .allowsHitTesting(desk.notice == nil)
            if let source = desk.passage {
                WorldPassageView(source: source).id(source)
            }
            if let message = desk.notice {
                JournalNotice(message: message) { desk.notice = nil }
            }
        }
        .id(desk.visualStyle)
        .animation(still ? nil : .easeOut(duration: 0.14), value: desk.page)
        .tint(Ink.amber).foregroundStyle(Ink.cream)
        #if DEBUG
        .overlay(alignment: .topLeading) {
            if DepthLab.enabled || DepthLab.overlayEnabled { DepthLabOverlay() }
        }
        #endif
        .onChange(of: scenePhase) { _, state in desk.setActive(state == .active) }
        .onReceive(NotificationCenter.default.publisher(for: RoomSprites.failed)) { _ in desk.useClassicAfterArtFailure() }
    }
}
