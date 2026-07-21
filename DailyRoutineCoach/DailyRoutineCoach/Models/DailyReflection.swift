import Foundation
import SwiftData

@Model
final class DailyReflection {
    var id: UUID
    var date: Date
    var wins: String
    var blockers: String
    var tomorrowFocus: String

    init(
        id: UUID = UUID(),
        date: Date,
        wins: String = "",
        blockers: String = "",
        tomorrowFocus: String = ""
    ) {
        self.id = id
        self.date = date
        self.wins = wins
        self.blockers = blockers
        self.tomorrowFocus = tomorrowFocus
    }
}
