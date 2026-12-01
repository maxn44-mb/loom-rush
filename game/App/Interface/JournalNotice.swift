import SwiftUI

struct JournalNotice: View {
    let message: String
    let acknowledge: () -> Void
    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.48).ignoresSafeArea()
            WorksPlate {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        RecordIllustration()
                            .frame(width: 52, height: 60).accessibilityHidden(true)
                        WorksTitle("Field journal", size: 21)
                            .accessibilityAddTraits(.isHeader).accessibilityFocused($focused)
                    }
                    Text(message).font(WorksMetal.body)
                        .foregroundStyle(WorksMetal.cream).fixedSize(horizontal: false, vertical: true)
                    WorksAction(title: "Continue", mark: .arrow, primary: true, action: acknowledge)
                        .accessibilityIdentifier("journal.acknowledge")
                }.padding(18)
            }
            .frame(maxWidth: 340).padding(.horizontal, 18)
            .accessibilityAddTraits(.isModal)
        }.onAppear { focused = true }
    }
}
