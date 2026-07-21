import SwiftUI
import SwiftData

struct ReflectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Routine.createdAt) private var routines: [Routine]
    @Query(sort: \RoutineLog.date, order: .reverse) private var logs: [RoutineLog]
    @Query(sort: \DailyReflection.date, order: .reverse) private var reflections: [DailyReflection]

    let coachService: CoachService
    let statsService: StatsService

    @State private var wins = ""
    @State private var blockers = ""
    @State private var tomorrowFocus = ""

    var body: some View {
        let summary = coachService.nightlySummary(routines: routines, logs: logs)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Night Review")
                            .font(.title.bold())
                        Text(summary.message)
                            .font(.headline)
                        Text(summary.nextStep)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Daily reflection")
                            .font(.headline)
                        TextField("What went well?", text: $wins, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                        TextField("What got in the way?", text: $blockers, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                        TextField("Tomorrow's main focus", text: $tomorrowFocus, axis: .vertical)
                            .textFieldStyle(.roundedBorder)

                        Button("Save Reflection") {
                            saveReflection()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                    }
                    .padding()
                    .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    if let latest = reflections.first {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Latest entry")
                                .font(.headline)
                            Text(latest.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Wins: \(latest.wins)")
                            Text("Blockers: \(latest.blockers)")
                            Text("Tomorrow: \(latest.tomorrowFocus)")
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                }
                .padding()
            }
            .navigationTitle("Reflection")
            .onAppear(perform: loadLatestReflection)
        }
    }

    private func loadLatestReflection() {
        guard let latest = reflections.first else { return }
        wins = latest.wins
        blockers = latest.blockers
        tomorrowFocus = latest.tomorrowFocus
    }

    private func saveReflection() {
        let today = Calendar.current.startOfDay(for: .now)
        let existing = reflections.first { Calendar.current.isDate($0.date, inSameDayAs: today) }

        if let existing {
            existing.wins = wins
            existing.blockers = blockers
            existing.tomorrowFocus = tomorrowFocus
        } else {
            let reflection = DailyReflection(
                date: today,
                wins: wins,
                blockers: blockers,
                tomorrowFocus: tomorrowFocus
            )
            modelContext.insert(reflection)
        }

        do {
            try modelContext.save()
        } catch {
            print("Failed to save reflection: \(error)")
        }
    }
}
