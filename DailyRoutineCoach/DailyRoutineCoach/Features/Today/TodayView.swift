import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Routine.createdAt) private var routines: [Routine]
    @Query(sort: \RoutineLog.date, order: .reverse) private var logs: [RoutineLog]

    let coachService: CoachService
    let notificationService: NotificationService
    let statsService: StatsService

    private let calendar = Calendar.current

    var todaysRoutines: [Routine] {
        routines
            .filter { $0.isScheduled(for: .now, calendar: calendar) }
            .sorted { $0.startDate(on: .now, calendar: calendar) < $1.startDate(on: .now, calendar: calendar) }
    }

    var progressRate: Double {
        guard !todaysRoutines.isEmpty else { return 0 }
        let completed = todaysRoutines.filter { routine in
            log(for: routine)?.status == .done
        }.count
        return Double(completed) / Double(todaysRoutines.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerCard
                    summaryCard

                    if todaysRoutines.isEmpty {
                        ContentUnavailableView(
                            "No routines for today",
                            systemImage: "calendar.badge.exclamationmark",
                            description: Text("Create a time-based routine to build your day.")
                        )
                    } else {
                        timelineView
                    }
                }
                .padding()
            }
            .navigationTitle("Today")
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(Date.now.formatted(date: .complete, time: .omitted))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Run the day on time.")
                        .font(.title.bold())
                    Text("Your routine now lives as a timeline with pre-alerts and follow-up confirmation.")
                        .foregroundStyle(.secondary)
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(Color.teal.opacity(0.15), lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: progressRate)
                        .stroke(Color.teal, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(progressRate, format: .percent.precision(.fractionLength(0)))
                        .font(.headline)
                }
                .frame(width: 88, height: 88)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var summaryCard: some View {
        let summary = coachService.nightlySummary(routines: routines, logs: logs)

        return VStack(alignment: .leading, spacing: 10) {
            Text("Tonight's checkpoint")
                .font(.headline)
            Text(summary.message)
                .font(.subheadline)
            Text(summary.nextStep)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.teal)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var timelineView: some View {
        VStack(spacing: 18) {
            ForEach(Array(todaysRoutines.enumerated()), id: \.element.id) { index, routine in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle()
                            .fill(routine.tintColor)
                            .frame(width: 14, height: 14)

                        if index < todaysRoutines.count - 1 {
                            Rectangle()
                                .fill(routine.tintColor.opacity(0.25))
                                .frame(width: 2, height: 140)
                        }
                    }

                    timelineCard(for: routine)
                }
            }
        }
    }

    private func timelineCard(for routine: Routine) -> some View {
        let currentLog = log(for: routine)
        let status = currentLog?.status ?? .pending

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(routine.timeRangeText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(routine.tintColor)
                    Text(routine.title)
                        .font(.headline)
                    if !routine.detail.isEmpty {
                        Text(routine.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                statusBadge(for: status)
            }

            HStack(spacing: 12) {
                Label("Alert \(routine.preAlertMinutes)m before", systemImage: "bell")
                Label("Confirm \(routine.confirmationDelayMinutes)m after", systemImage: "checkmark.message")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                actionButton(title: "Done", tint: .teal) {
                    updateStatus(for: routine, status: .done)
                }
                actionButton(title: "Not Done", tint: .red.opacity(0.85)) {
                    updateStatus(for: routine, status: .notDone)
                }
                actionButton(title: "Delayed", tint: .orange) {
                    updateStatus(for: routine, status: .delayed)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func statusBadge(for status: RoutineCompletionStatus) -> some View {
        Text(status.title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(statusColor(for: status).opacity(0.15), in: Capsule())
            .foregroundStyle(statusColor(for: status))
    }

    private func actionButton(title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.bordered)
            .tint(tint)
    }

    private func statusColor(for status: RoutineCompletionStatus) -> Color {
        switch status {
        case .pending:
            return .gray
        case .done:
            return .teal
        case .notDone:
            return .red
        case .delayed:
            return .orange
        }
    }

    private func log(for routine: Routine) -> RoutineLog? {
        let start = calendar.startOfDay(for: .now)
        return logs.first {
            $0.routineID == routine.id && calendar.isDate($0.date, inSameDayAs: start)
        }
    }

    private func updateStatus(for routine: Routine, status: RoutineCompletionStatus) {
        let log = existingOrNewLog(for: routine)
        log.status = status
        log.completedAt = status == .done ? .now : nil
        if status == .delayed {
            log.delayCount += 1
            Task {
                await notificationService.scheduleDelayConfirmation(for: routine)
            }
        }
        save()
    }

    private func existingOrNewLog(for routine: Routine) -> RoutineLog {
        if let existing = log(for: routine) {
            return existing
        }

        let log = RoutineLog(routineID: routine.id, date: calendar.startOfDay(for: .now))
        modelContext.insert(log)
        return log
    }

    private func save() {
        do {
            try modelContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
}
