import XCTest
@testable import Straddle

final class SessionFilterTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 20) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private var sessions: [PokerSession] {
        [
            PokerSession(date: date(2026, 12, 18), game: "NLH", stakes: "1/2", venue: "Aria", buyIn: 200, cashOut: 500),
            PokerSession(date: date(2026, 12, 2), game: "PLO", stakes: "2/5", venue: "Wynn", buyIn: 500, cashOut: 300),
            PokerSession(date: date(2026, 11, 20), game: "NLH", stakes: "1/2", venue: "aria ", buyIn: 200, cashOut: 100),
            PokerSession(date: date(2026, 1, 5), game: "NLH", stakes: "2/5", venue: "Aria", buyIn: 500, cashOut: 900),
            PokerSession(date: date(2025, 12, 30), game: "NLH", stakes: "1/2", venue: "Aria", buyIn: 200, cashOut: 250)
        ]
    }

    private var now: Date { date(2026, 12, 19, hour: 12) }

    private func count(_ filter: SessionFilter) -> Int {
        filter.apply(sessions, now: now, calendar: calendar).count
    }

    func testPeriods() {
        var filter = SessionFilter()
        XCTAssertEqual(count(filter), 5)
        filter.period = .thisMonth
        XCTAssertEqual(count(filter), 2)
        filter.period = .lastMonth
        XCTAssertEqual(count(filter), 1)
        filter.period = .last30
        XCTAssertEqual(count(filter), 3)
        filter.period = .thisYear
        XCTAssertEqual(count(filter), 4)
        filter.period = .last12Months
        XCTAssertEqual(count(filter), 5)
    }

    func testCustomRangeIncludesWholeDaysInEitherOrder() {
        var filter = SessionFilter()
        filter.period = .custom
        filter.customStart = date(2026, 12, 18, hour: 9)
        filter.customEnd = date(2026, 11, 20, hour: 9)
        XCTAssertEqual(count(filter), 3)
    }

    func testAttributesIgnoreCaseAndSpacesAndCombine() {
        var filter = SessionFilter()
        filter.venue = "Aria"
        XCTAssertEqual(count(filter), 4)
        filter.stakes = "1/2"
        XCTAssertEqual(count(filter), 3)
        filter.game = "PLO"
        XCTAssertEqual(count(filter), 0)
        XCTAssertTrue(filter.isActive)
        XCTAssertTrue(filter.hasAttributeFilters)
        XCTAssertFalse(SessionFilter().isActive)
    }
}
