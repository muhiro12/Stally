import Foundation
import SwiftData

/// Occurrence writes address individual records, including several on the same day.
public enum MarkOperations {
    /// Distinct marked days within the inclusive span from registration through today.
    public struct MarkedDayShare: Equatable, Sendable {
        /// The local registration day represented at midnight GMT for civil date formatting.
        public let firstDay: Date
        public let markedDays: Int
        public let totalDays: Int

        public var fraction: Double {
            Double(markedDays) / Double(totalDays)
        }
    }

    /// Uses the same local day as quick recording. A future registration has no elapsed span.
    public static func markedDayShare(for item: Item, today: String, timeZone: TimeZone) -> MarkedDayShare? {
        let first = localDateTime(at: item.createdAt, includesTime: false, timeZone: timeZone)
        let formats = [CivilDate.dayLength: "yyyy-MM-dd"]
        guard first <= today,
              let start = try? CivilDate.parse(first, formats: formats),
              let end = try? CivilDate.parse(today, formats: formats),
              let elapsed = CivilDate.calendar.dateComponents([.day], from: start, to: end).day else {
            return nil
        }
        let markedDays = countsByDay(for: item, in: first...today).count
        return .init(firstDay: start, markedDays: markedDays, totalDays: elapsed + 1)
    }

    /// Returns occurrence date/minute descending, then registration time descending and UUID ascending.
    public static func orderedMarks(for item: Item) -> [ItemMark] {
        sorted(item.marks ?? [])
    }

    /// Returns individual occurrences on the recorded civil day, in the same order as Item history.
    public static func orderedMarks(for item: Item, on day: String) -> [ItemMark] {
        let matches = (item.marks ?? []).filter { mark in
            mark.localDateTime.prefix(CivilDate.dayLength) == day
        }
        return sorted(matches)
    }

    /// Counts occurrences by their recorded Gregorian day within the inclusive display range.
    public static func countsByDay(for item: Item, in days: ClosedRange<String>) -> [String: Int] {
        var counts = [String: Int]()
        for mark in item.marks ?? [] {
            let day = String(mark.localDateTime.prefix(CivilDate.dayLength))
            if days.contains(day) {
                counts[day, default: 0] += 1
            }
        }
        return counts
    }

    /// Captures the caller's local Gregorian day or minute; no absolute timestamp is inferred.
    public static func localDateTime(at date: Date, includesTime: Bool) -> String {
        localDateTime(at: date, includesTime: includesTime, timeZone: .current)
    }

    private static func localDateTime(at date: Date, includesTime: Bool, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = .init(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = includesTime ? "yyyy-MM-dd'T'HH:mm" : "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// Adds a new occurrence even when another has identical date knowledge.
    @discardableResult
    public static func add(to item: Item, localDateTime: String, context: ModelContext) throws -> ItemMark {
        try RecordMutation.validate(context, models: [item])
        let writer = ModelContext(context.container)
        writer.autosaveEnabled = false
        let savedItem = try ItemOperations.item(context: writer, uuid: item.uuid)
        guard savedItem.isMarkRecordingEnabled else {
            throw RecordError.recordingPaused
        }
        try CivilDate.validateMark(localDateTime)
        let mark = ItemMark(item: savedItem, localDateTime: localDateTime)
        writer.insert(mark)
        try RecordMutation.save(writer)
        _ = try ItemOperations.item(context: context, uuid: item.uuid)
        return try self.mark(uuid: mark.uuid, context: context)
    }

    /// Correction remains available while recording is paused and retains registration metadata.
    /// Delayed editors supply the original date/minute to reject changes saved since review.
    public static func correct(
        _ mark: ItemMark,
        localDateTime: String,
        context: ModelContext,
        original: String? = nil
    ) throws {
        try RecordMutation.validate(context, models: [mark])
        try CivilDate.validateMark(localDateTime)
        let writer = ModelContext(context.container)
        writer.autosaveEnabled = false
        let saved = try self.mark(uuid: mark.uuid, context: writer)
        if let original {
            guard saved.localDateTime == original else {
                throw RecordError.staleReview
            }
        }
        saved.localDateTime = localDateTime
        try RecordMutation.save(writer)
        _ = try self.mark(uuid: mark.uuid, context: context)
    }

    /// Undoes the acknowledged addition by identity, even if another Mark was added afterward.
    public static func undoAddition(uuid: UUID, context: ModelContext) throws {
        let mark = try mark(uuid: uuid, context: context)
        try delete(mark, context: context)
    }

    /// Deletes exactly this occurrence, preserving its Item and sibling Marks.
    public static func delete(_ mark: ItemMark, context: ModelContext) throws {
        try RecordMutation.validate(context, models: [mark])
        let writer = ModelContext(context.container)
        writer.autosaveEnabled = false
        let saved = try self.mark(uuid: mark.uuid, context: writer)
        let itemID = saved.item?.uuid
        if let itemID {
            _ = try ItemOperations.item(context: writer, uuid: itemID)
        }
        writer.delete(saved)
        try RecordMutation.save(writer)
        if let itemID {
            _ = try ItemOperations.item(context: context, uuid: itemID)
        }
    }

    private static func sorted(_ marks: [ItemMark]) -> [ItemMark] {
        marks.sorted { first, second in
            if first.localDateTime != second.localDateTime {
                return first.localDateTime > second.localDateTime
            }
            if first.createdAt != second.createdAt {
                return first.createdAt > second.createdAt
            }
            return first.uuid.uuidString < second.uuid.uuidString
        }
    }

    /// Resolves one Mark by UUID, rejecting missing or ambiguous identities.
    public static func mark(uuid: UUID, context: ModelContext) throws -> ItemMark {
        try RecordMutation.uniqueRecord(matching: #Predicate { $0.uuid == uuid }, context: context)
    }
}
