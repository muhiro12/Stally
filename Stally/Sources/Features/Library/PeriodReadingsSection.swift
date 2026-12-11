import MHUI
import StallyLibrary
import SwiftUI

struct PeriodReadingsSection: View {
    private static let shareSignificantDigits = 1...3

    @Environment(Item.self)
    private var item
    @Environment(\.markToday)
    private var today
    let shareReport: (String) -> Void
    @State private var errorMessage: String?

    var body: some View {
        let readings = try? PeriodReadingOperations.readings(for: item, today: today)
        Section {
            if let readings {
                readingRow("Current Period", reading: readings.current)
                readingRow("Recorded Time Together", reading: readings.cumulative)
                if let share = readings.cumulative?.elapsedShare {
                    elapsedShare(share)
                }
            } else {
                Text("Review conflicting periods before calculating time together.")
            }
            StallyActionButton(.shareTimeTogether) {
                do {
                    let reportDate = MarkOperations.localDateTime(at: .now, includesTime: false)
                    let text = try PeriodReadingOperations.shareText(for: item, today: reportDate)
                    shareReport(text)
                    errorMessage = nil
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
        } header: {
            MHSectionHeader("Time Together")
        } footer: {
            VStack(alignment: .leading) {
                MHSectionFooter("Only recorded periods are added. Gaps are excluded.")
                if readings?.current?.hasApproximation == true || readings?.cumulative?.hasApproximation == true {
                    MHSectionFooter("Calculated from differences in recorded years or months, plus exact days.")
                }
            }
        }
    }

    private func elapsedShare(_ share: PeriodReading.ElapsedShare) -> some View {
        let firstDay = Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: .gmt).format(share.firstDay)
        // Keep a gap visible even when the recorded share is close to 100 percent.
        let percent = FloatingPointFormatStyle<Double>.Percent()
            .precision(.significantDigits(Self.shareSignificantDigits))
            .rounded(rule: .down)
        return Gauge(value: share.fraction) {
            Text("Share of days together since \(firstDay)")
        } currentValueLabel: {
            Text(share.fraction, format: percent)
        }
        .gaugeStyle(.linearCapacity)
    }

    private func readingRow(_ title: LocalizedStringKey, reading: PeriodReading?) -> some View {
        VStack(alignment: .leading) {
            Text(title).mhRowTitle()
            if let reading, reading.includedCount > 0 {
                if reading.hasApproximation {
                    let daysPerYear = 365.2425
                    let estimate = reading.estimatedDays / daysPerYear
                    let years = estimate.formatted(.number.precision(.fractionLength(0...1)))
                    Text("About \(years) years")
                    Text(basis(reading)).mhRowSupporting()
                } else {
                    Text("\(reading.exactDays) days")
                }
                if reading.excludedCount > 0 {
                    Text("Calculable subtotal. \(reading.excludedCount) periods have unknown or future boundaries.")
                        .mhRowSupporting()
                }
                if reading.mayOverlap {
                    Text("Partial dates may overlap. This estimate assumes separate periods.")
                        .mhRowSupporting()
                }
            } else {
                Text("Not enough recorded dates").mhRowSupporting()
            }
        }
    }
    private func basis(_ reading: PeriodReading) -> LocalizedStringResource {
        let years = reading.approximateYears
        let months = reading.approximateMonths
        let days = reading.exactDays
        return "Years: \(years), months: \(months), days: \(days)"
    }
}
