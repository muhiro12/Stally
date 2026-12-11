import Foundation

struct MarkCalendarMonth {
    static let daysPerWeek = 7

    let interval: DateInterval
    let previous: Date?
    let days: [Date]

    init?(containing date: Date, calendar: Calendar) {
        guard let month = calendar.dateInterval(of: .month, for: date),
              let firstWeek = calendar.dateInterval(of: .weekOfYear, for: month.start),
              let lastDay = calendar.date(byAdding: .day, value: -1, to: month.end),
              let lastWeek = calendar.dateInterval(of: .weekOfYear, for: lastDay),
              let count = calendar.dateComponents([.day], from: firstWeek.start, to: lastWeek.end).day else {
            return nil
        }
        interval = month
        previous = calendar.date(byAdding: .month, value: -1, to: month.start).flatMap { date in
            calendar.component(.era, from: date) == 1 ? date : nil
        }
        days = (0..<count).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: firstWeek.start)
        }
    }
}
