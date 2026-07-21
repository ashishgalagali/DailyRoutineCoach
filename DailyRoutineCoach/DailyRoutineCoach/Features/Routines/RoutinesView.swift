import SwiftUI
import SwiftData

struct RoutinesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Routine.createdAt) private var routines: [Routine]

    let notificationService: NotificationService

    @State private var showingEditor = false
    @State private var selectedRoutine: Routine?

    var body: some View {
        NavigationStack {
            List {
                ForEach(routines.sorted { lhs, rhs in
                    (lhs.startHour, lhs.startMinute) < (rhs.startHour, rhs.startMinute)
                }) { routine in
                    Button {
                        selectedRoutine = routine
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: routine.icon)
                                .foregroundStyle(routine.tintColor)
                                .frame(width: 34, height: 34)
                                .background(routine.tintColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(routine.title)
                                    .foregroundStyle(.primary)
                                Text("\(routine.timeRangeText) • \(routine.frequency.title)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if routine.reminderEnabled {
                                Image(systemName: "bell.badge.fill")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .onDelete(perform: deleteRoutines)
            }
            .navigationTitle("Routines")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        selectedRoutine = nil
                        showingEditor = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingEditor) {
                RoutineEditorView(notificationService: notificationService)
            }
            .sheet(item: $selectedRoutine) { routine in
                RoutineEditorView(routine: routine, notificationService: notificationService)
            }
        }
    }

    private func deleteRoutines(at offsets: IndexSet) {
        let sortedRoutines = routines.sorted { lhs, rhs in
            (lhs.startHour, lhs.startMinute) < (rhs.startHour, rhs.startMinute)
        }

        for index in offsets {
            let routine = sortedRoutines[index]
            modelContext.delete(routine)

            Task {
                await notificationService.removeNotification(for: routine)
            }
        }

        do {
            try modelContext.save()
        } catch {
            print("Failed to delete routine: \(error)")
        }
    }
}
