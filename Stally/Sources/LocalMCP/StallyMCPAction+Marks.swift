#if os(macOS)
import AppIntents
import MCP

extension StallyMCPAction {
    static var addMark: Self {
        .init(
            "add_mark",
            AddMarkIntent.self,
            [.item, .localDateTime],
            .nonDestructive,
            detail: "Add one occurrence. Repeating adds another."
        ) { input in
            let intent = AddMarkIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.localDateTime = try input.string(.localDateTime)
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.mark) ?? .null
        }
    }

    static var correctMark: Self {
        .init(
            "correct_mark",
            CorrectMarkIntent.self,
            [.mark, .localDateTime],
            .change,
            detail: nil
        ) { input in
            let intent = CorrectMarkIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.mark = try input.mark
            intent.localDateTime = try input.string(.localDateTime)
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var deleteMark: Self {
        .init(
            "delete_mark",
            DeleteMarkIntent.self,
            [.mark],
            .change,
            detail: nil
        ) { input in
            let intent = DeleteMarkIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.mark = try input.mark
            try await intent.delete {
                let question = String(localized: "Delete this Mark?")
                let target = StallyMCPOutput.summary(intent.mark)
                try await input.access.confirm(DeleteMarkIntent.title, details: "\(question)\n\n\(target)")
            }
            return .bool(true)
        }
    }

    static var getItemMarks: Self {
        .init(
            "get_item_marks",
            GetItemMarksIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetItemMarksIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return .array((result.value ?? []).map(StallyMCPOutput.mark))
        }
    }

    static var recordNow: Self {
        .init(
            "record_now",
            RecordNowIntent.self,
            [.item],
            .nonDestructive,
            detail: "Add one occurrence for the current local minute. Repeating adds another."
        ) { input in
            let intent = RecordNowIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.mark) ?? .null
        }
    }

    static var recordToday: Self {
        .init(
            "record_today",
            RecordTodayIntent.self,
            [.item],
            .nonDestructive,
            detail: "Add one occurrence for the local day. Repeating adds another."
        ) { input in
            let intent = RecordTodayIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.mark) ?? .null
        }
    }
}
#endif
