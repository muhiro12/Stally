import MHUI
import StallyLibrary
import SwiftUI

struct MarkActivitySection: View {
    private static let cellInset: CGFloat = 2
    private static let cornerRadius: CGFloat = 6
    private static let dotSize: CGFloat = 4
    private static let emptyOpacity = 0.08
    private static let opacityStep = 0.2
    private static let maximumIntensity = 3
    @Environment(\.locale)
    private var locale
    @Environment(\.markToday)
    private var today
    let items: [Item]
    let selectDay: (String) -> Void

    @State private var selectedMonth: Date?

    private var calendar: Calendar {
        var result = RecordDateDraft.calendar
        result.locale = locale
        return result
    }

    var body: some View {
        let formatter = RecordDateDraft.formatter("yyyy-MM-dd")
        if let current = formatter.date(from: today),
           let month = MarkCalendarMonth(containing: min(selectedMonth ?? current, current), calendar: calendar) {
            let first = formatter.string(from: month.interval.start)
            let end = formatter.string(from: month.interval.end)
            let counts = totals(in: first...min(end, today))
            Section {
                VStack {
                    monthControls(month, today: current)
                    grid(month, formatter: formatter, counts: counts)
                }
                .environment(\.calendar, calendar)
                .environment(\.timeZone, .gmt)
            } header: {
                MHSectionHeader("Mark Calendar")
            }
        }
    }

    private func monthControls(_ month: MarkCalendarMonth, today: Date) -> some View {
        HStack {
            monthButton("Previous Month", symbol: "chevron.backward") {
                selectedMonth = month.previous
            }
            .disabled(month.previous == nil)
            Spacer()
            Text(month.interval.start, format: .dateTime.year().month(.wide))
                .font(.headline)
            Spacer()
            monthButton("Next Month", symbol: "chevron.forward") {
                selectedMonth = calendar.isDate(month.interval.end, equalTo: today, toGranularity: .month)
                    ? nil : month.interval.end
            }
            .disabled(month.interval.end > today)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }

    private func monthButton(_ title: LocalizedStringKey, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .frame(minWidth: LibraryLayout.minimumControlSize, minHeight: LibraryLayout.minimumControlSize)
                .contentShape(.rect)
        }
    }

    private func totals(in range: ClosedRange<String>) -> [String: Int] {
        var totals = [String: Int]()
        for item in items {
            totals.merge(MarkOperations.countsByDay(for: item, in: range), uniquingKeysWith: +)
        }
        return totals
    }

    private func grid(_ month: MarkCalendarMonth, formatter: DateFormatter, counts: [String: Int]) -> some View {
        let columns = MarkCalendarMonth.daysPerWeek
        return Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow {
                ForEach(month.days.prefix(columns), id: \.self) { date in
                    Text(date, format: .dateTime.weekday(.narrow))
                        .mhTextStyle(.caption, colorRole: .secondaryText)
                        .accessibilityHidden(true)
                }
            }
            ForEach(0 ..< month.days.count / columns, id: \.self) { week in
                GridRow {
                    ForEach(month.days.dropFirst(week * columns).prefix(columns), id: \.self) { date in
                        let key = formatter.string(from: date)
                        if date >= month.interval.start, date < month.interval.end {
                            dayButton(date, key: key, count: counts[key, default: 0])
                                .disabled(key > today)
                        } else {
                            Color.clear.accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }

    private func dayButton(_ date: Date, key: String, count: Int) -> some View {
        Button {
            selectDay(key)
        } label: {
            Text(date, format: .dateTime.day())
                .font(.caption.monospacedDigit())
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: LibraryLayout.minimumControlSize)
                .background {
                    RoundedRectangle(cornerRadius: Self.cornerRadius)
                        .fill(cellColor(count))
                        .padding(Self.cellInset)
                }
                .overlay {
                    if key == today {
                        RoundedRectangle(cornerRadius: Self.cornerRadius)
                            .strokeBorder(Color.primary)
                            .padding(Self.cellInset)
                    }
                }
                .overlay(alignment: .bottom) {
                    if count > 0 {
                        Circle()
                            .frame(width: Self.dotSize, height: Self.dotSize)
                            .padding(.bottom, Self.cornerRadius)
                    }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(date, format: .dateTime.year().month().day().weekday(.wide)))
        .accessibilityValue(Text("\(count) Marks"))
    }

    private func cellColor(_ count: Int) -> Color {
        guard count > 0 else {
            return .secondary.opacity(Self.emptyOpacity)
        }
        let intensity = Double(min(count, Self.maximumIntensity))
        return Color.markActionAccent.opacity(Self.opacityStep * intensity)
    }
}
