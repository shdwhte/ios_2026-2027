import XCTest
@testable import TaskTracker

final class AIParsersTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(day: Int, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func extractor(nowDay: Int = 8, nowHour: Int = 10) -> DeadlineExtractor {
        let fixed = date(day: nowDay, hour: nowHour)
        return DeadlineExtractor(calendar: calendar, now: { fixed })
    }

    // MARK: DeadlineExtractor

    func testTomorrow() {
        let result = extractor().extract(from: "Купити молоко завтра")
        XCTAssertEqual(result?.date, date(day: 9, hour: 18))
    }

    func testDayAfterTomorrowIsNotParsedAsTomorrow() {
        let result = extractor().extract(from: "Здати лабу післязавтра")
        XCTAssertEqual(result?.date, date(day: 10, hour: 18))
    }

    func testTodayBefore18() {
        let result = extractor(nowHour: 10).extract(from: "Подзвонити сьогодні")
        XCTAssertEqual(result?.date, date(day: 8, hour: 18))
    }

    func testTodayAfter18IsNotInThePast() {
        let result = extractor(nowHour: 20).extract(from: "Подзвонити сьогодні")
        XCTAssertEqual(result?.date, date(day: 8, hour: 23, minute: 59))
    }

    func testCaseInsensitive() {
        let result = extractor().extract(from: "ЗАВТРА контрольна")
        XCTAssertEqual(result?.date, date(day: 9, hour: 18))
    }

    // MARK: PriorityDetector

    func testUrgentIsHigh() {
        XCTAssertEqual(PriorityDetector().detect(in: "Терміново здати звіт").priority, .high)
    }

    func testNegatedUrgentIsLow() {
        XCTAssertEqual(PriorityDetector().detect(in: "Прибрати не терміново").priority, .low)
    }

    func testNoKeywordsIsMedium() {
        let result = PriorityDetector().detect(in: "Купити хліб")
        XCTAssertEqual(result.priority, .medium)
        XCTAssertNil(result.range)
    }
}