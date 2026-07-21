import Foundation
import SwiftData
import UserNotifications

@MainActor
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let confirmationCategoryID = "ROUTINE_CONFIRMATION"
    static let actionDone = "ROUTINE_DONE"
    static let actionNotDone = "ROUTINE_NOT_DONE"
    static let actionDelayed = "ROUTINE_DELAYED"

    private let center = UNUserNotificationCenter.current()
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        super.init()
        center.delegate = self
        registerCategories()
    }

    func requestAuthorizationIfNeeded() async {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            if !granted {
                print("Notification access not granted.")
            }
        } catch {
            print("Failed to request notification authorization: \(error)")
        }
    }

    func syncNotification(for routine: Routine) async {
        await removeNotification(for: routine)

        guard routine.reminderEnabled else {
            return
        }

        for schedule in recurringSchedules(for: routine) {
            await schedulePreAlert(for: routine, schedule: schedule)
            await scheduleConfirmation(for: routine, schedule: schedule)
        }
    }

    func syncNotifications(for routines: [Routine]) async {
        for routine in routines {
            await syncNotification(for: routine)
        }
    }

    func scheduleDelayConfirmation(for routine: Routine) async {
        await scheduleDelayedConfirmation(for: routine, after: routine.delayMinutes)
    }

    func removeNotification(for routine: Routine) async {
        let requests = await pendingNotificationRequests()
        let identifiers = requests
            .map(\.identifier)
            .filter { $0.hasPrefix(routine.id.uuidString) }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard
            let routineIDString = response.notification.request.content.userInfo["routineID"] as? String,
            let routineID = UUID(uuidString: routineIDString)
        else {
            return
        }

        let context = ModelContext(modelContainer)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        let descriptor = FetchDescriptor<RoutineLog>()
        let logs = (try? context.fetch(descriptor)) ?? []
        let existingLog = logs.first {
            $0.routineID == routineID && calendar.isDate($0.date, inSameDayAs: today)
        }
        let log = existingLog ?? RoutineLog(routineID: routineID, date: today)

        if existingLog == nil {
            context.insert(log)
        }

        switch response.actionIdentifier {
        case Self.actionDone:
            log.status = .done
            log.completedAt = .now
        case Self.actionNotDone:
            log.status = .notDone
            log.completedAt = nil
        case Self.actionDelayed:
            log.status = .delayed
            log.delayCount += 1
            let routines = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
            if let routine = routines.first(where: { $0.id == routineID }) {
                await scheduleDelayedConfirmation(for: routine, after: routine.delayMinutes)
            }
        default:
            break
        }

        try? context.save()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }

    private func registerCategories() {
        let done = UNNotificationAction(identifier: Self.actionDone, title: "Done")
        let notDone = UNNotificationAction(identifier: Self.actionNotDone, title: "Not Done")
        let delayed = UNNotificationAction(identifier: Self.actionDelayed, title: "Delayed")

        let category = UNNotificationCategory(
            identifier: Self.confirmationCategoryID,
            actions: [done, notDone, delayed],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([category])
    }

    private func recurringSchedules(for routine: Routine) -> [RecurringRoutineSchedule] {
        switch routine.frequency {
        case .daily:
            return [RecurringRoutineSchedule(anchorDate: nextDateForDailyRoutine(routine), weekday: nil, identifierSuffix: "daily")]
        case .weekdays:
            return nextDates(for: routine, weekdays: [2, 3, 4, 5, 6])
        case .customDays:
            return nextDates(for: routine, weekdays: routine.selectedWeekdays)
        }
    }

    private func nextDateForDailyRoutine(_ routine: Routine) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let candidate = routine.startDate(on: today, calendar: calendar)
        if candidate > .now {
            return candidate
        }
        return routine.startDate(on: calendar.date(byAdding: .day, value: 1, to: today) ?? today, calendar: calendar)
    }

    private func nextDates(for routine: Routine, weekdays: [Int]) -> [RecurringRoutineSchedule] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        return weekdays.compactMap { weekday in
            for offset in 0..<14 {
                guard let candidate = calendar.date(byAdding: .day, value: offset, to: today) else {
                    continue
                }
                let scheduledStart = routine.startDate(on: candidate, calendar: calendar)
                if calendar.component(.weekday, from: candidate) == weekday && scheduledStart > .now {
                    return RecurringRoutineSchedule(anchorDate: candidate, weekday: weekday, identifierSuffix: "weekday-\(weekday)")
                }
            }
            return nil
        }
    }

    private func schedulePreAlert(for routine: Routine, schedule: RecurringRoutineSchedule) async {
        let date = routine.preAlertDate(on: schedule.anchorDate)
        let content = UNMutableNotificationContent()
        content.title = routine.title
        content.body = "\(routine.timeRangeText). Starts in \(routine.preAlertMinutes) minutes."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifier(for: routine, kind: "pre", suffix: schedule.identifierSuffix),
            content: content,
            trigger: calendarTrigger(for: date, defaultWeekday: schedule.weekday)
        )

        try? await center.add(request)
    }

    private func scheduleConfirmation(for routine: Routine, schedule: RecurringRoutineSchedule) async {
        let date = routine.confirmationDate(on: schedule.anchorDate)
        let content = confirmationContent(for: routine)

        let request = UNNotificationRequest(
            identifier: identifier(for: routine, kind: "confirm", suffix: schedule.identifierSuffix),
            content: content,
            trigger: calendarTrigger(for: date, defaultWeekday: schedule.weekday)
        )

        try? await center.add(request)
    }

    private func scheduleDelayedConfirmation(for routine: Routine, after minutes: Int) async {
        let content = confirmationContent(for: routine)
        let request = UNNotificationRequest(
            identifier: identifier(for: routine, kind: "delay", anchor: .now),
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(
                timeInterval: TimeInterval(max(minutes, 1) * 60),
                repeats: false
            )
        )

        try? await center.add(request)
    }

    private func confirmationContent(for routine: Routine) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Confirm: \(routine.title)"
        content.body = "Did you complete this routine?"
        content.sound = .default
        content.categoryIdentifier = Self.confirmationCategoryID
        content.userInfo = ["routineID": routine.id.uuidString]
        return content
    }

    private func identifier(for routine: Routine, kind: String, anchor: Date) -> String {
        "\(routine.id.uuidString)-\(kind)-\(Int(anchor.timeIntervalSince1970))"
    }

    private func identifier(for routine: Routine, kind: String, suffix: String) -> String {
        "\(routine.id.uuidString)-\(kind)-\(suffix)"
    }

    private func calendarTrigger(for date: Date, defaultWeekday: Int?) -> UNCalendarNotificationTrigger {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.hour, .minute], from: date)

        if defaultWeekday != nil {
            components.weekday = calendar.component(.weekday, from: date)
        }

        return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
    }

    private func pendingNotificationRequests() async -> [UNNotificationRequest] {
        await withCheckedContinuation { continuation in
            center.getPendingNotificationRequests { requests in
                continuation.resume(returning: requests)
            }
        }
    }
}

private struct RecurringRoutineSchedule {
    let anchorDate: Date
    let weekday: Int?
    let identifierSuffix: String
}
