import Foundation

struct CoachService {
    func nightlySummary(
        routines: [Routine],
        logs: [RoutineLog],
        date: Date = .now,
        calendar: Calendar = .current
    ) -> NightlySummary {
        let todaysRoutines = routines.filter { $0.isScheduled(for: date, calendar: calendar) }
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? date

        let todaysLogs = logs.filter { $0.date >= startOfDay && $0.date < endOfDay }
        let completed = todaysLogs.filter(\.isComplete).count
        let total = max(todaysRoutines.count, 1)
        let completionRate = Double(completed) / Double(total)

        let message: String
        let nextStep: String

        switch completionRate {
        case 0.85...:
            message = "Strong work. You followed through on the day and stacked real momentum."
            nextStep = "Tomorrow, protect your first routine early and keep the streak alive."
        case 0.5..<0.85:
            message = "Solid effort, but there is room to tighten execution."
            nextStep = "Tomorrow, lock in your highest-impact habit before noon."
        default:
            message = "Today slipped. That happens. What matters is the reset."
            nextStep = "Tomorrow, cut the plan down and complete the first two routines no matter what."
        }

        return NightlySummary(
            completionRate: completionRate,
            completedCount: completed,
            totalCount: todaysRoutines.count,
            message: message,
            nextStep: nextStep
        )
    }
}

struct NightlySummary {
    let completionRate: Double
    let completedCount: Int
    let totalCount: Int
    let message: String
    let nextStep: String
}
