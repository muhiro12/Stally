import Foundation

struct MarkCalendarMonth {
    static let daysPerWeek = 7
    private static let weeksPerPage = 6

    let interval: DateInterval
    let days: [Date]

    init?(containing date: Date, calendar: Calendar) {
        guard let month = calendar.dateInterval(of: .month, for: date),
              let firstWeek = calendar.dateInterval(of: .weekOfYear, for: month.start) else {
            return nil
        }
        interval = month
        // Keep all pages the same height, including months that need a sixth row.
        let count = Self.weeksPerPage * Self.daysPerWeek
        days = (0..<count).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: firstWeek.start)
        }
    }
}
