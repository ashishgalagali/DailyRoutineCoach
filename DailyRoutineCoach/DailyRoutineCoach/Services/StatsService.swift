import Foundation

struct StatsService {
    func completionRate(
        for routines: [Routine],
        logs: [RoutineLog],
        in interval: DateInterval,
        calendar: Calendar = .current
    ) -> Double {
        let matchingLogs = logs.filter { interval.contains($0.date) }
        let scheduledDays = scheduledRoutineCount(for: routines, in: interval, calendar: calendar)
        guard scheduledDays > 0 else { return 0 }
        let completedCount = matchingLogs.filter(\.isComplete).count
        return Double(completedCount) / Double(scheduledDays)
    }

    func weeklyPoints(
        routines: [Routine],
        logs: [RoutineLog],
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> [StatsPoint] {
        let start = calendar.dateInterval(of: .weekOfYear, for: referenceDate)?.start ?? referenceDate

        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else {
                return nil
            }
            return point(for: date, routines: routines, logs: logs, calendar: calendar)
        }
    }

    func monthlyPoints(
        routines: [Routine],
        logs: [RoutineLog],
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> [StatsPoint] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: referenceDate) else {
            return []
        }

        var points: [StatsPoint] = []
        var current = monthInterval.start

        while current < monthInterval.end {
            points.append(point(for: current, routines: routines, logs: logs, calendar: calendar))
            guard let next = calendar.date(byAdding: .day, value: 1, to: current) else {
                break
            }
            current = next
        }

        return points
    }

    private func point(
        for date: Date,
        routines: [Routine],
        logs: [RoutineLog],
        calendar: Calendar
    ) -> StatsPoint {
        let dayStart = calendar.startOfDay(for: date)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart
        let todaysLogs = logs.filter { $0.date >= dayStart && $0.date < nextDay }
        let scheduled = routines.filter { $0.isScheduled(for: date, calendar: calendar) }.count
        let completed = todaysLogs.filter(\.isComplete).count
        let completionRate = scheduled == 0 ? 0 : Double(completed) / Double(scheduled)

        return StatsPoint(date: dayStart, completionRate: completionRate)
    }

    private func scheduledRoutineCount(
        for routines: [Routine],
        in interval: DateInterval,
        calendar: Calendar
    ) -> Int {
        var count = 0
        var current = calendar.startOfDay(for: interval.start)

        while current < interval.end {
            count += routines.filter { $0.isScheduled(for: current, calendar: calendar) }.count
            guard let next = calendar.date(byAdding: .day, value: 1, to: current) else {
                break
            }
            current = next
        }

        return count
    }
}

struct StatsPoint: Identifiable {
    let id = UUID()
    let date: Date
    let completionRate: Double
}
