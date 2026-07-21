import Foundation
import SwiftData
import SwiftUI

@Model
final class Routine {
    var id: UUID
    var title: String
    var detail: String
    var category: String
    var icon: String
    var colorHex: String
    var createdAt: Date
    var reminderEnabled: Bool
    var frequencyRawValue: String
    var selectedWeekdays: [Int]
    var isRequired: Bool
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var preAlertMinutes: Int
    var confirmationDelayMinutes: Int
    var delayMinutes: Int

    init(
        id: UUID = UUID(),
        title: String,
        detail: String = "",
        category: String = "General",
        icon: String = "bolt.heart.fill",
        colorHex: String = "#0F766E",
        createdAt: Date = .now,
        reminderEnabled: Bool = true,
        frequency: RoutineFrequency = .daily,
        selectedWeekdays: [Int] = [],
        isRequired: Bool = true,
        startHour: Int = 7,
        startMinute: Int = 30,
        endHour: Int = 7,
        endMinute: Int = 45,
        preAlertMinutes: Int = 5,
        confirmationDelayMinutes: Int = 5,
        delayMinutes: Int = 10
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.category = category
        self.icon = icon
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.reminderEnabled = reminderEnabled
        self.frequencyRawValue = frequency.rawValue
        self.selectedWeekdays = selectedWeekdays
        self.isRequired = isRequired
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.preAlertMinutes = preAlertMinutes
        self.confirmationDelayMinutes = confirmationDelayMinutes
        self.delayMinutes = delayMinutes
    }

    var frequency: RoutineFrequency {
        get { RoutineFrequency(rawValue: frequencyRawValue) ?? .daily }
        set { frequencyRawValue = newValue.rawValue }
    }

    func isScheduled(for date: Date, calendar: Calendar = .current) -> Bool {
        switch frequency {
        case .daily:
            return true
        case .weekdays:
            let weekday = calendar.component(.weekday, from: date)
            return (2...6).contains(weekday)
        case .customDays:
            let weekday = calendar.component(.weekday, from: date)
            return selectedWeekdays.contains(weekday)
        }
    }

    func startDate(on date: Date, calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = startHour
        components.minute = startMinute
        components.second = 0
        return calendar.date(from: components) ?? date
    }

    func endDate(on date: Date, calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = endHour
        components.minute = endMinute
        components.second = 0
        return calendar.date(from: components) ?? date
    }

    func preAlertDate(on date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .minute, value: -preAlertMinutes, to: startDate(on: date, calendar: calendar)) ?? date
    }

    func confirmationDate(on date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .minute, value: confirmationDelayMinutes, to: endDate(on: date, calendar: calendar)) ?? date
    }

    var tintColor: Color {
        Color(hex: colorHex) ?? .teal
    }

    var timeRangeText: String {
        "\(formattedTime(hour: startHour, minute: startMinute)) - \(formattedTime(hour: endHour, minute: endMinute))"
    }

    private func formattedTime(hour: Int, minute: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return formatter.string(from: Calendar.current.date(from: components) ?? .now)
    }
}

enum RoutineFrequency: String, CaseIterable, Identifiable {
    case daily
    case weekdays
    case customDays

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily:
            return "Daily"
        case .weekdays:
            return "Weekdays"
        case .customDays:
            return "Custom days"
        }
    }
}

extension Color {
    init?(hex: String) {
        let cleaned = hex.replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = Int(cleaned, radix: 16) else {
            return nil
        }

        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255

        self.init(red: red, green: green, blue: blue)
    }
}
