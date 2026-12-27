import Foundation
import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct MarkDayCountTests {
    @Test
    func countsUseTheRecordedDayAndFollowCorrectionsAndUndo() throws {
        let context = ModelContext(try StallyModelContainerFactory.inMemory())
        let item = try ItemOperations.create(context: context, name: "Notebook")
        let firstDay = "2026-10-31"
        let lastDay = "2026-11-01"
        let range = firstDay...lastDay
        try MarkOperations.add(to: item, localDateTime: "2026-10-30", context: context)
        let timed = try MarkOperations.add(to: item, localDateTime: "2026-10-31T23:59", context: context)
        let added = try MarkOperations.add(to: item, localDateTime: firstDay, context: context)
        #expect(MarkOperations.countsByDay(for: item, in: range) == [firstDay: 2])
        #expect(MarkOperations.orderedMarks(for: item, on: firstDay).map(\.uuid) == [timed.uuid, added.uuid])
        try MarkOperations.correct(added, localDateTime: lastDay, context: context)
        #expect(MarkOperations.countsByDay(for: item, in: range) == [firstDay: 1, lastDay: 1])
        #expect(MarkOperations.orderedMarks(for: item, on: lastDay).map(\.uuid) == [added.uuid])
        try MarkOperations.undoAddition(uuid: added.uuid, context: context)
        #expect(MarkOperations.countsByDay(for: item, in: range) == [firstDay: 1])
        #expect(MarkOperations.orderedMarks(for: item, on: lastDay).isEmpty)
    }

    @Test
    func markedDaysCountBothEndpointsAndIgnoreRepeatedAndOutOfRangeMarks() throws {
        let context = ModelContext(try StallyModelContainerFactory.inMemory())
        let item = try ItemOperations.create(context: context, name: "Notebook")
        let calendar = CivilDate.calendar
        let registration = DateComponents(year: 2_024, month: 2, day: 28, hour: 23)
        item.createdAt = try #require(calendar.date(from: registration))
        try context.save()
        let first = "2024-02-28"
        let last = "2024-03-01"
        #expect(MarkOperations.markedDayShare(for: item, today: "2024-02-27", timeZone: .gmt) == nil)
        #expect(MarkOperations.markedDayShare(for: item, today: first, timeZone: .gmt)?.fraction == 0)
        try MarkOperations.add(to: item, localDateTime: first, context: context)
        #expect(MarkOperations.markedDayShare(for: item, today: first, timeZone: .gmt)?.fraction == 1)
        for day in ["2024-02-27", "2024-02-28T11:15", last, "2024-03-02"] {
            try MarkOperations.add(to: item, localDateTime: day, context: context)
        }
        let share = try #require(MarkOperations.markedDayShare(for: item, today: last, timeZone: .gmt))
        #expect(share.totalDays == 3)
        #expect(share.markedDays == 2)
        #expect(share.fraction == 2.0 / 3)
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let local = try #require(MarkOperations.markedDayShare(for: item, today: last, timeZone: tokyo))
        #expect(local.totalDays == 2)
        #expect(local.markedDays == 1)
        #expect(!context.hasChanges)
    }
}
