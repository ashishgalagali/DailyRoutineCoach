import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Routine.createdAt) private var routines: [Routine]

    let coachService: CoachService
    let notificationService: NotificationService
    let statsService: StatsService

    var body: some View {
        TabView {
            TodayView(
                coachService: coachService,
                notificationService: notificationService,
                statsService: statsService
            )
            .tabItem {
                Label(AppTab.today.title, systemImage: AppTab.today.systemImage)
            }

            StatsView(statsService: statsService)
                .tabItem {
                    Label(AppTab.stats.title, systemImage: AppTab.stats.systemImage)
                }

            RoutinesView(notificationService: notificationService)
                .tabItem {
                    Label(AppTab.routines.title, systemImage: AppTab.routines.systemImage)
                }

            ReflectionView(coachService: coachService, statsService: statsService)
                .tabItem {
                    Label(AppTab.reflection.title, systemImage: AppTab.reflection.systemImage)
                }
        }
        .tint(.teal)
        .task {
            await notificationService.syncNotifications(for: routines)
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }

            Task {
                await notificationService.syncNotifications(for: routines)
            }
        }
        .background(
            LinearGradient(
                colors: [Color(.systemBackground), Color.teal.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}

#Preview {
    let container = try! ModelContainer(for: Routine.self, RoutineLog.self, DailyReflection.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))

    ContentView(
        coachService: CoachService(),
        notificationService: NotificationService(modelContainer: container),
        statsService: StatsService()
    )
    .modelContainer(container)
}
