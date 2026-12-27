import MHUI
import StallyLibrary
import SwiftUI

struct ItemPeriodHistory: View {
    @Environment(\.mhTheme)
    private var theme
    @Environment(Item.self)
    private var item

    var body: some View {
        let periods = PeriodOperations.orderedPeriods(for: item)
        List {
            MHContainerContent {
                if periods.isEmpty {
                    Label {
                        VStack(alignment: .leading, spacing: theme.spacing.inline) {
                            Text("No Periods Yet").mhRowTitle()
                            Text("Keep the beginning and ending, even when dates are uncertain.")
                                .mhRowSupporting()
                        }
                    } icon: {
                        Image(systemName: "calendar").mhForegroundStyle(.secondaryText)
                    }
                }
                ForEach(periods) { period in
                    ItemPeriodRow(input: .init(
                        start: period.startLocalDate, end: period.endLocalDate, isOngoing: period.isOngoing
                    ))
                }
            }
        }
        .mhListChrome(.content)
        .navigationTitle("Periods")
    }
}
