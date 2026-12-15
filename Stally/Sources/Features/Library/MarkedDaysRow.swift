import MHUI
import StallyLibrary
import SwiftUI

struct MarkedDaysRow: View {
    private static let significantDigits = 1...3

    @Environment(Item.self)
    private var item
    @Environment(\.markToday)
    private var today
    @Environment(\.locale)
    private var locale
    @Environment(\.timeZone)
    private var timeZone

    var body: some View {
        if let share = MarkOperations.markedDayShare(for: item, today: today, timeZone: timeZone) {
            let date = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, timeZone: .gmt)
            let firstDay = date.format(share.firstDay)
            // Preserve the difference between nearly every day and every day.
            let percent = FloatingPointFormatStyle<Double>.Percent()
                .precision(.significantDigits(Self.significantDigits))
                .rounded(rule: .down)
            VStack(alignment: .leading) {
                Text("Days marked since \(firstDay)")
                    .mhRowTitle()
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Text(verbatim: "\(share.markedDays.formatted()) / \(share.totalDays.formatted())")
                        .mhRowSupporting()
                    Spacer()
                    Text(share.fraction, format: percent)
                        .monospacedDigit()
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}
