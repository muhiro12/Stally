import StallyLibrary
import SwiftUI

struct MarkActivitySection: View {
    private static let monthsPerBatch = 12

    @Environment(\.locale)
    private var locale
    @Environment(\.markToday)
    private var today
    let items: [Item]
    @Binding var selectedPage: Int?
    let selectDay: (String) -> Void

    @State private var earliestLoadedPage: Int?

    private var calendar: Calendar {
        var result = RecordDateDraft.calendar
        result.locale = locale
        return result
    }

    var body: some View {
        let formatter = RecordDateDraft.formatter("yyyy-MM-dd")
        if let current = formatter.date(from: today),
           let first = calendar.date(from: DateComponents(year: 1, month: 1, day: 1)),
           let latest = calendar.dateComponents([.month], from: first, to: current).month {
            let page = min(selectedPage ?? latest, latest)
            let earliest = max(0, min(earliestLoadedPage ?? (latest - Self.monthsPerBatch), page - 1))
            VStack {
                if let date = calendar.date(byAdding: .month, value: page, to: first) {
                    monthControls(date, page: page, latest: latest)
                }
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 0) {
                        ForEach(earliest...latest, id: \.self) { index in
                            MarkCalendarPage(firstMonth: first, index: index, items: items, selectDay: selectDay)
                                .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.paging)
                .scrollPosition(
                    id: Binding<Int?>(get: { page }, set: { selectedPage = $0 }),
                    anchor: .center
                )
                // Limit the initial scroll targets and extend the range before reaching its edge.
                .onChange(of: selectedPage) { _, selected in
                    if let selected, earliest > 0, selected <= earliest + 1 {
                        earliestLoadedPage = max(0, earliest - Self.monthsPerBatch)
                    }
                }
                .onChange(of: latest) { previous, current in
                    if (selectedPage ?? previous) >= min(previous, current) {
                        selectedPage = current
                    }
                }
            }
            .environment(\.calendar, calendar)
            .environment(\.timeZone, .gmt)
        }
    }

    private func monthControls(_ date: Date, page: Int, latest: Int) -> some View {
        HStack {
            monthButton("Previous Month", symbol: "chevron.backward") {
                selectedPage = page - 1
            }
            .disabled(page == 0)
            Spacer()
            Text(date, format: .dateTime.year().month(.wide))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            monthButton("Next Month", symbol: "chevron.forward") {
                selectedPage = page + 1
            }
            .disabled(page == latest)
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
}
