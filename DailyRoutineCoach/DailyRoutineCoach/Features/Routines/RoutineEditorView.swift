import SwiftUI
import SwiftData

struct RoutineEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let routine: Routine?
    let notificationService: NotificationService

    @State private var title = ""
    @State private var detail = ""
    @State private var category = "General"
    @State private var icon = "sun.max.fill"
    @State private var colorHex = "#0F766E"
    @State private var reminderEnabled = true
    @State private var startTime = Date.now
    @State private var endTime = Date.now.addingTimeInterval(15 * 60)
    @State private var preAlertMinutes = 5
    @State private var confirmationDelayMinutes = 5
    @State private var delayMinutes = 10
    @State private var frequency: RoutineFrequency = .daily
    @State private var selectedWeekdays: Set<Int> = []
    @State private var isRequired = true

    init(routine: Routine? = nil, notificationService: NotificationService) {
        self.routine = routine
        self.notificationService = notificationService
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Routine") {
                    TextField("Title", text: $title)
                    TextField("Details", text: $detail, axis: .vertical)
                    TextField("Category", text: $category)
                    TextField("SF Symbol", text: $icon)
                    TextField("Color hex", text: $colorHex)
                }

                Section("Schedule") {
                    DatePicker("Start", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: $endTime, displayedComponents: .hourAndMinute)

                    Picker("Frequency", selection: $frequency) {
                        ForEach(RoutineFrequency.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }

                    if frequency == .customDays {
                        weekdayPicker
                    }

                    Toggle("Required routine", isOn: $isRequired)
                }

                Section("Notifications") {
                    Toggle("Enable notifications", isOn: $reminderEnabled)

                    if reminderEnabled {
                        Stepper("Reminder before start: \(preAlertMinutes) min", value: $preAlertMinutes, in: 0...60)
                        Stepper("Confirmation after end: \(confirmationDelayMinutes) min", value: $confirmationDelayMinutes, in: 1...60)
                        Stepper("Delay option snooze: \(delayMinutes) min", value: $delayMinutes, in: 1...60)
                    }
                }
            }
            .navigationTitle(routine == nil ? "New Routine" : "Edit Routine")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveRoutine()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear(perform: loadExistingValues)
        }
    }

    private var weekdayPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Days")
                .font(.subheadline.weight(.semibold))

            ForEach(1...7, id: \.self) { weekday in
                let title = Calendar.current.weekdaySymbols[weekday - 1]
                Toggle(title, isOn: Binding(
                    get: { selectedWeekdays.contains(weekday) },
                    set: { isSelected in
                        if isSelected {
                            selectedWeekdays.insert(weekday)
                        } else {
                            selectedWeekdays.remove(weekday)
                        }
                    }
                ))
            }
        }
    }

    private func loadExistingValues() {
        guard let routine else { return }

        title = routine.title
        detail = routine.detail
        category = routine.category
        icon = routine.icon
        colorHex = routine.colorHex
        reminderEnabled = routine.reminderEnabled
        frequency = routine.frequency
        selectedWeekdays = Set(routine.selectedWeekdays)
        isRequired = routine.isRequired
        preAlertMinutes = routine.preAlertMinutes
        confirmationDelayMinutes = routine.confirmationDelayMinutes
        delayMinutes = routine.delayMinutes

        startTime = makeDate(hour: routine.startHour, minute: routine.startMinute)
        endTime = makeDate(hour: routine.endHour, minute: routine.endMinute)
    }

    private func saveRoutine() {
        let startComponents = Calendar.current.dateComponents([.hour, .minute], from: startTime)
        let endComponents = Calendar.current.dateComponents([.hour, .minute], from: endTime)

        let savedRoutine: Routine

        if let routine {
            routine.title = title
            routine.detail = detail
            routine.category = category
            routine.icon = icon
            routine.colorHex = colorHex
            routine.reminderEnabled = reminderEnabled
            routine.frequency = frequency
            routine.selectedWeekdays = selectedWeekdays.sorted()
            routine.isRequired = isRequired
            routine.startHour = startComponents.hour ?? 7
            routine.startMinute = startComponents.minute ?? 30
            routine.endHour = endComponents.hour ?? 7
            routine.endMinute = endComponents.minute ?? 45
            routine.preAlertMinutes = preAlertMinutes
            routine.confirmationDelayMinutes = confirmationDelayMinutes
            routine.delayMinutes = delayMinutes
            savedRoutine = routine
        } else {
            let newRoutine = Routine(
                title: title,
                detail: detail,
                category: category,
                icon: icon,
                colorHex: colorHex,
                reminderEnabled: reminderEnabled,
                frequency: frequency,
                selectedWeekdays: selectedWeekdays.sorted(),
                isRequired: isRequired,
                startHour: startComponents.hour ?? 7,
                startMinute: startComponents.minute ?? 30,
                endHour: endComponents.hour ?? 7,
                endMinute: endComponents.minute ?? 45,
                preAlertMinutes: preAlertMinutes,
                confirmationDelayMinutes: confirmationDelayMinutes,
                delayMinutes: delayMinutes
            )
            modelContext.insert(newRoutine)
            savedRoutine = newRoutine
        }

        do {
            try modelContext.save()
            Task {
                await notificationService.syncNotification(for: savedRoutine)
            }
            dismiss()
        } catch {
            print("Failed to save routine: \(error)")
        }
    }

    private func makeDate(hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? .now
    }
}
