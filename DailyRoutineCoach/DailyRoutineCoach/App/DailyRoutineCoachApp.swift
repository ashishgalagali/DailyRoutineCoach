import SwiftUI
import SwiftData

@main
struct DailyRoutineCoachApp: App {
    private let sharedModelContainer: ModelContainer
    private let notificationService: NotificationService
    private static let storeURL = URL.applicationSupportDirectory.appending(path: "RoutineCoach.store")

    init() {
        let schema = Schema([
            Routine.self,
            RoutineLog.self,
            DailyReflection.self
        ])

        let configuration = ModelConfiguration(
            "RoutineCoach",
            schema: schema,
            url: Self.storeURL
        )

        sharedModelContainer = Self.makeModelContainer(schema: schema, configuration: configuration)

        notificationService = NotificationService(modelContainer: sharedModelContainer)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(
                coachService: CoachService(),
                notificationService: notificationService,
                statsService: StatsService()
            )
            .task {
                await notificationService.requestAuthorizationIfNeeded()
            }
        }
        .modelContainer(sharedModelContainer)
    }

    private static func makeModelContainer(schema: Schema, configuration: ModelConfiguration) -> ModelContainer {
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            purgeIncompatibleStore()

            do {
                return try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                fatalError("Failed to create ModelContainer after reset: \(error)")
            }
        }
    }

    private static func purgeIncompatibleStore() {
        let fileManager = FileManager.default
        let urls = [
            storeURL,
            storeURL.appendingPathExtension("sqlite"),
            storeURL.appendingPathExtension("sqlite-shm"),
            storeURL.appendingPathExtension("sqlite-wal"),
            storeURL.deletingPathExtension().appendingPathExtension("sqlite"),
            storeURL.deletingPathExtension().appendingPathExtension("sqlite-shm"),
            storeURL.deletingPathExtension().appendingPathExtension("sqlite-wal")
        ]

        for url in urls where fileManager.fileExists(atPath: url.path()) {
            try? fileManager.removeItem(at: url)
        }
    }
}
