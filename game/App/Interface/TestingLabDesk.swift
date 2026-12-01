#if DEBUG
import SwiftUI
import RushCore

/// A route register in the castle. The plates and room names come from the same
/// atlas and seeded generator used for the visit.
struct TestingLabDesk: View {
    @EnvironmentObject private var desk: Cabinet

    var body: some View {
        Station(title: "Testing lab", district: "brass") { _ in
            if let chapter = desk.labChapter {
                HStack(spacing: 12) {
                    Button { desk.labChapter = nil } label: {
                        HStack(spacing: 6) {
                            Glyph(.arrow, WorksMetal.brass, 12).rotationEffect(.degrees(180))
                            Text("All worlds").font(WorksMetal.body)
                        }.frame(minHeight: 44)
                    }.accessibilityIdentifier("lab.worlds")
                    Spacer(minLength: 0)
                    Button { desk.visitLabMenu(chapter) } label: {
                        HStack(spacing: 6) {
                            Glyph(.lamp, WorksMetal.brass, 13)
                            Text("Visit main menu").font(WorksMetal.body)
                        }.frame(minHeight: 44)
                    }.accessibilityIdentifier("lab.menu." + chapter.rawValue)
                }
                .fixedSize(horizontal: false, vertical: true)
                .buttonStyle(CabinetPress())
                WorksTitle(chapter.title, size: 23)
                lastFireflyButton(chapter)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(chapter.rooms, id: \.self) { number in
                        let room = RoomGenerator.make(seed: Cabinet.labSeed, number: number)
                        Button { desk.visitLabRoom(number) } label: {
                            HStack(spacing: 10) {
                                Text(String(format: "%02d", number)).font(WorksMetal.number)
                                    .foregroundStyle(WorksMetal.brass)
                                Text(room.name).font(WorksMetal.body)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                Glyph(room.isBoss ? .bell : .play, WorksMetal.brass, 14)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(CabinetPress())
                        .accessibilityLabel("Play room \(number), \(room.name)")
                        .accessibilityIdentifier("lab.room.\(number)")
                    }
                }
            } else {
                Text("Visit a world’s main menu, or choose a room to practise. Your saved round stays at its door.")
                    .font(WorksMetal.body).fixedSize(horizontal: false, vertical: true)
                lastFireflyButton(desk.profile.homeWorld)
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(JourneyWorld.allCases, id: \.self) { chapter in
                        worldRow(chapter)
                    }
                }
            }
        }
    }

    private func lastFireflyButton(_ chapter: JourneyWorld) -> some View {
        Button { desk.practiseLastFirefly(in: chapter) } label: {
            HStack(spacing: 10) {
                WorksSprite("firefly_courier", frame: 0, count: 2)
                    .frame(width: 30, height: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text("One firefly short").font(WorksMetal.body)
                    Text("\(chapter.title) · Clear one room to light the third shrine.")
                        .font(WorksMetal.small).foregroundStyle(WorksMetal.brass)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Glyph(.play, WorksMetal.brass, 13)
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(CabinetPress())
        .accessibilityIdentifier("lab.lastFirefly")
    }

    private func worldRow(_ chapter: JourneyWorld) -> some View {
        HStack(spacing: 8) {
            Button { desk.visitLabMenu(chapter) } label: {
                HStack(spacing: 10) {
                    WorksSprite("atrium-" + (chapter == .works ? "brass" : chapter.rawValue))
                        .frame(width: 52, height: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(chapter.title).font(WorksMetal.body)
                        Text("Visit main menu")
                            .font(WorksMetal.small).foregroundStyle(WorksMetal.brass)
                    }.fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 3)
                .frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Visit the main menu for \(chapter.title)")
            .accessibilityIdentifier("lab.world." + chapter.rawValue)
            Button { desk.labChapter = chapter } label: {
                HStack(spacing: 5) {
                    Text("Rooms").font(WorksMetal.small)
                    Glyph(.arrow, WorksMetal.brass, 12)
                }
                .padding(.horizontal, 5).frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Choose a room in \(chapter.title)")
            .accessibilityIdentifier("lab.rooms." + chapter.rawValue)
        }
        .buttonStyle(CabinetPress())
    }
}
#endif
