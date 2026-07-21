import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \Routine.createdAt) private var routines: [Routine]
    @Query(sort: \RoutineLog.date) private var logs: [RoutineLog]

    let statsService: StatsService

    var weeklyPoints: [StatsPoint] {
        statsService.weeklyPoints(routines: routines, logs: logs)
    }

    var monthlyPoints: [StatsPoint] {
        statsService.monthlyPoints(routines: routines, logs: logs)
    }

    var weeklyAverage: Double {
        guard !weeklyPoints.isEmpty else { return 0 }
        return weeklyPoints.map(\.completionRate).reduce(0, +) / Double(weeklyPoints.count)
    }

    var monthlyAverage: Double {
        guard !monthlyPoints.isEmpty else { return 0 }
        return monthlyPoints.map(\.completionRate).reduce(0, +) / Double(monthlyPoints.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    statsCard(title: "Weekly consistency", value: weeklyAverage)
                    weeklyChart
                    statsCard(title: "Monthly consistency", value: monthlyAverage)
                    monthlyChart
                }
                .padding()
            }
            .navigationTitle("Stats")
        }
    }

    private func statsCard(title: String, value: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(value, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 40, weight: .bold, design: .rounded))
            Text("Consistency beats intensity. Aim to keep this trend moving up.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var weeklyChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This week")
                .font(.headline)

            Chart(weeklyPoints) { point in
                BarMark(
                    x: .value("Day", point.date, unit: .day),
                    y: .value("Completion", point.completionRate)
                )
                .foregroundStyle(.teal.gradient)
            }
            .frame(height: 220)
            .chartYAxis {
                AxisMarks(position: .leading, values: [0, 0.25, 0.5, 0.75, 1.0])
            }
        }
        .padding()
        .background(Color.teal.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var monthlyChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This month")
                .font(.headline)

            Chart(monthlyPoints) { point in
                LineMark(
                    x: .value("Date", point.date, unit: .day),
                    y: .value("Completion", point.completionRate)
                )
                .foregroundStyle(.blue.gradient)

                AreaMark(
                    x: .value("Date", point.date, unit: .day),
                    y: .value("Completion", point.completionRate)
                )
                .foregroundStyle(.blue.opacity(0.12))
            }
            .frame(height: 220)
            .chartYAxis {
                AxisMarks(position: .leading, values: [0, 0.25, 0.5, 0.75, 1.0])
            }
        }
        .padding()
        .background(Color.blue.opacity(0.05), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
