#if os(macOS)
import AppIntents
import MCP

extension StallyMCPAction {
    static var addPeriod: Self {
        .init(
            "add_period",
            AddPeriodIntent.self,
            [.item, .start, .end, .boolean("ongoing", default: true)],
            .nonDestructive,
            detail: nil
        ) { input in
            let intent = AddPeriodIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.start = input.arguments["start"]?.stringValue
            intent.end = input.arguments["end"]?.stringValue
            intent.ongoing = try input.boolean("ongoing")
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.period) ?? .null
        }
    }

    static var correctPeriod: Self {
        .init(
            "correct_period",
            CorrectPeriodIntent.self,
            [
                .period,
                .start,
                .end,
                .boolean("clearStart", default: false),
                .boolean("clearEnd", default: false),
                .continuation
            ],
            .change,
            detail: nil
        ) { input in
            let intent = CorrectPeriodIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.period = try input.period
            intent.start = input.arguments["start"]?.stringValue
            intent.end = input.arguments["end"]?.stringValue
            intent.clearStart = try input.boolean("clearStart")
            intent.clearEnd = try input.boolean("clearEnd")
            guard let continuation = try PeriodContinuationChange(rawValue: input.string(.continuation)) else {
                throw StallyMCPInput.invalid
            }
            intent.continuation = continuation
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var deletePeriod: Self {
        .init(
            "delete_period",
            DeletePeriodIntent.self,
            [.period],
            .change,
            detail: nil
        ) { input in
            let intent = DeletePeriodIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.period = try input.period
            try await intent.delete {
                let question = String(localized: "Delete this period?")
                let target = StallyMCPOutput.summary(intent.period)
                try await input.access.confirm(DeletePeriodIntent.title, details: "\(question)\n\n\(target)")
            }
            return .bool(true)
        }
    }

    static var endPeriod: Self {
        .init(
            "end_period",
            EndPeriodIntent.self,
            [.period, .end],
            .change,
            detail: nil
        ) { input in
            let intent = EndPeriodIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.period = try input.period
            intent.end = input.arguments["end"]?.stringValue
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var getItemPeriods: Self {
        .init(
            "get_item_periods",
            GetItemPeriodsIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetItemPeriodsIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return .array((result.value ?? []).map(StallyMCPOutput.period))
        }
    }

    static var getPeriodReadings: Self {
        .init(
            "get_period_readings",
            GetPeriodReadingsIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetPeriodReadingsIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return result.value.map(MCP.Value.string) ?? .null
        }
    }

    static var resumePeriod: Self {
        .init(
            "resume_period",
            ResumePeriodIntent.self,
            [.period, .start],
            .nonDestructive,
            detail: nil
        ) { input in
            let intent = ResumePeriodIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.period = try input.period
            intent.start = input.arguments["start"]?.stringValue
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.period) ?? .null
        }
    }
}
#endif
