import Foundation

/// Период фильтра на главном экране.
enum FilterPeriod: String, CaseIterable, Identifiable {
    case all = "All time"
    case thisMonth = "This month"
    case lastMonth = "Last month"
    case last30 = "Last 30 days"
    case last90 = "Last 90 days"
    case thisYear = "This year"
    case last12Months = "Last 12 months"
    case custom = "Custom range"

    var id: String { rawValue }
}

/// Фильтр сессий: период + площадка / лимит / игра. Пустые поля = «все».
struct SessionFilter: Equatable {
    var period: FilterPeriod = .all
    var customStart: Date = Calendar.current.date(byAdding: .month, value: -1, to: .now) ?? .now
    var customEnd: Date = .now
    var venue: String?
    var stakes: String?
    var game: String?

    var isActive: Bool { period != .all || hasAttributeFilters }
    var hasAttributeFilters: Bool { venue != nil || stakes != nil || game != nil }

    /// Интервал дат выбранного периода; nil — без ограничения.
    func dateInterval(now: Date = .now, calendar: Calendar = .current) -> DateInterval? {
        let today = calendar.startOfDay(for: now)
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: today) ?? now
        func month(offset: Int) -> DateInterval? {
            guard let startOfThis = calendar.date(from: calendar.dateComponents([.year, .month], from: now)),
                  let start = calendar.date(byAdding: .month, value: offset, to: startOfThis),
                  let end = calendar.date(byAdding: .month, value: 1, to: start) else { return nil }
            return DateInterval(start: start, end: end)
        }
        switch period {
        case .all:
            return nil
        case .thisMonth:
            return month(offset: 0)
        case .lastMonth:
            return month(offset: -1)
        case .last30:
            return calendar.date(byAdding: .day, value: -30, to: now).map { DateInterval(start: $0, end: endOfToday) }
        case .last90:
            return calendar.date(byAdding: .day, value: -90, to: now).map { DateInterval(start: $0, end: endOfToday) }
        case .thisYear:
            return calendar.date(from: calendar.dateComponents([.year], from: now)).map { DateInterval(start: $0, end: endOfToday) }
        case .last12Months:
            return calendar.date(byAdding: .year, value: -1, to: now).map { DateInterval(start: $0, end: endOfToday) }
        case .custom:
            let first = calendar.startOfDay(for: min(customStart, customEnd))
            let lastDay = calendar.startOfDay(for: max(customStart, customEnd))
            let end = calendar.date(byAdding: .day, value: 1, to: lastDay) ?? lastDay
            return DateInterval(start: first, end: end)
        }
    }

    /// Совпадает ли сессия по площадке / лимиту / игре (без учёта дат).
    func matchesAttributes(_ session: PokerSession) -> Bool {
        func same(_ value: String, _ filter: String?) -> Bool {
            guard let filter else { return true }
            return value.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(filter) == .orderedSame
        }
        return same(session.venue, venue) && same(session.stakes, stakes) && same(session.game, game)
    }

    func apply(_ sessions: [PokerSession], now: Date = .now, calendar: Calendar = .current) -> [PokerSession] {
        let interval = dateInterval(now: now, calendar: calendar)
        return sessions.filter { session in
            if let interval, !(session.date >= interval.start && session.date < interval.end) { return false }
            return matchesAttributes(session)
        }
    }

    /// Короткая подпись периода для чипа и заголовка.
    func periodTitle(calendar: Calendar = .current) -> String {
        guard period == .custom else { return period.rawValue }
        let first = min(customStart, customEnd)
        let last = max(customStart, customEnd)
        let sameYear = calendar.component(.year, from: first) == calendar.component(.year, from: last)
        let style: Date.FormatStyle = sameYear ? .dateTime.day().month(.abbreviated) : .dateTime.day().month(.abbreviated).year(.twoDigits)
        return "\(first.formatted(style)) – \(last.formatted(style))"
    }
}
