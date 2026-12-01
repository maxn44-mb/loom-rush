import SwiftUI
import RushSave

struct ArtStyleSettings: View {
    @EnvironmentObject private var desk: Cabinet

    var body: some View {
        WorksPlate {
            VStack(alignment: .leading, spacing: 7) {
                WorksTitle("Art style", size: 18, color: WorksMetal.brass)
                if !desk.canChangeVisualStyle {
                    Text("Return to the castle to change art style. Your round waits at the lit door.")
                        .font(WorksMetal.small)
                }
                ViewThatFits(in: .horizontal) {
                    HStack { choices }
                    VStack(alignment: .leading) { choices }
                }
                if desk.visualStyle == .inkAndCel {
                    Toggle("Paper finish", isOn: setting(\.paperFinish))
                    Toggle("Chamber arrangement", isOn: setting(\.chamberScore))
                }
            }
        }
    }

    private var choices: some View {
        ForEach(VisualStyle.allCases, id: \.self) { style in
            let selected = desk.visualStyle == style
            Button {
                desk.selectVisualStyle(style)
            } label: {
                HStack {
                    Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    Text(style == .classic ? "Classic" : "Ink & Cel")
                }
                .frame(minHeight: 44)
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(CabinetPress())
            .disabled(!desk.canChangeVisualStyle)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("settings.art." + style.rawValue)
        }
    }

    private func setting(_ key: WritableKeyPath<CabinetSettings, Bool>) -> Binding<Bool> {
        Binding(get: { desk.profile.settings[keyPath: key] }, set: {
            desk.profile.settings[keyPath: key] = $0
            desk.settingsChanged()
        })
    }
}
