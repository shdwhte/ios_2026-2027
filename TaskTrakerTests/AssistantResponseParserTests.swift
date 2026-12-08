import XCTest
@testable import TaskTracker

final class AssistantResponseParserTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func parse(_ raw: String) throws -> AIAssistantResult {
        try AssistantResponseParser.parse(raw, calendar: calendar)
    }

    func testParsesFullJSON() throws {
        let raw = #"{"title":"Купити молоко","priority":"high","due":"2026-12-09 18:00","reply":"Додала завдання на завтра."}"#
        let result = try parse(raw)
        XCTAssertEqual(result.task?.title, "Купити молоко")
        XCTAssertEqual(result.task?.priority, .high)
        let expected = calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 18))
        XCTAssertEqual(result.task?.dueDate, expected)
        XCTAssertEqual(result.reply, "Додала завдання на завтра.")
    }

    func testParsesJSONWrappedInMarkdownFence() throws {
        let raw = "```json\n{\"title\":\"Здати звіт\",\"priority\":\"low\",\"due\":null,\"reply\":\"Готово.\"}\n```"
        let result = try parse(raw)
        XCTAssertEqual(result.task?.title, "Здати звіт")
        XCTAssertEqual(result.task?.priority, .low)
        XCTAssertNil(result.task?.dueDate)
    }

    func testNullTitleMeansNoTask() throws {
        let result = try parse(#"{"title":null,"priority":"medium","due":null,"reply":"Це не схоже на завдання."}"#)
        XCTAssertNil(result.task)
        XCTAssertEqual(result.reply, "Це не схоже на завдання.")
    }

    func testUnknownPriorityFallsBackToMedium() throws {
        let result = try parse(#"{"title":"Щось","priority":"whatever","due":null,"reply":"Ок."}"#)
        XCTAssertEqual(result.task?.priority, .medium)
    }

    func testDateOnlyGets1800() throws {
        let result = try parse(#"{"title":"Щось","priority":"low","due":"2026-12-09","reply":"Ок."}"#)
        let expected = calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 18))
        XCTAssertEqual(result.task?.dueDate, expected)
    }

    func testReplyIsLimitedToTwoSentences() throws {
        let result = try parse(#"{"title":"Щось","priority":"low","due":null,"reply":"Перше. Друге. Третє. Четверте."}"#)
        XCTAssertEqual(result.reply, "Перше. Друге.")
    }

    func testInvalidJSONThrows() {
        XCTAssertThrowsError(try parse("це не json"))
        XCTAssertThrowsError(try parse("{ broken"))
    }

    func testEmptyReplyThrows() {
        XCTAssertThrowsError(try parse(#"{"title":"Щось","priority":"low","due":null,"reply":"  "}"#))
    }
}