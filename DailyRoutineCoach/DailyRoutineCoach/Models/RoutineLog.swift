import Foundation
import SwiftData

@Model
final class RoutineLog {
    var id: UUID
    var routineID: UUID
    var date: Date
    var note: String
    var statusRawValue: String
    var completedAt: Date?
    var delayCount: Int

    init(
        id: UUID = UUID(),
        routineID: UUID,
        date: Date,
        note: String = "",
        status: RoutineCompletionStatus = .pending,
        completedAt: Date? = nil,
        delayCount: Int = 0
    ) {
        self.id = id
        self.routineID = routineID
        self.date = date
        self.note = note
        self.statusRawValue = status.rawValue
        self.completedAt = completedAt
        self.delayCount = delayCount
    }

    var status: RoutineCompletionStatus {
        get { RoutineCompletionStatus(rawValue: statusRawValue) ?? .pending }
        set { statusRawValue = newValue.rawValue }
    }

    var isComplete: Bool {
        status == .done
    }
}

enum RoutineCompletionStatus: String, CaseIterable, Identifiable {
    case pending
    case done
    case notDone
    case delayed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pending:
            return "Pending"
        case .done:
            return "Done"
        case .notDone:
            return "Not Done"
        case .delayed:
            return "Delayed"
        }
    }
}
