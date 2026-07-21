enum AppTab: CaseIterable {
    case today
    case stats
    case routines
    case reflection

    var title: String {
        switch self {
        case .today:
            return "Today"
        case .stats:
            return "Stats"
        case .routines:
            return "Routines"
        case .reflection:
            return "Reflection"
        }
    }

    var systemImage: String {
        switch self {
        case .today:
            return "sun.max.fill"
        case .stats:
            return "chart.bar.xaxis"
        case .routines:
            return "checklist"
        case .reflection:
            return "moon.stars.fill"
        }
    }
}
