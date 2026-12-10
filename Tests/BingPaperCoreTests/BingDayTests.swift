import Foundation
import Testing
import BingPaperCore

@Suite("BingDay")
struct BingDayTests {
    @Test("Given Bing start date 20261210, when BingDay(bingStartDate:) parses it, then the day is 2026-12-10")
    func parsesBingStartDate() {
        let day = BingDay(bingStartDate: "20261210")
        #expect(day?.year == 2026)
        #expect(day?.month == 12)
        #expect(day?.day == 10)
        #expect(day?.isoString == "2026-12-10")
    }

    @Test(
        "Given a malformed or impossible start date, when BingDay(bingStartDate:) parses it, then it is nil",
        arguments: ["", "2026121", "202612100", "abcdefgh", "20261310", "20260230", "2026-12-1"]
    )
    func rejectsBadStartDate(_ value: String) {
        #expect(BingDay(bingStartDate: value) == nil)
    }

    @Test("Given ISO date 2026-01-05, when BingDay(isoString:) parses it, then isoString gives the same text back")
    func parsesISOString() {
        let day = BingDay(isoString: "2026-01-05")
        #expect(day?.year == 2026)
        #expect(day?.month == 1)
        #expect(day?.day == 5)
        #expect(day?.isoString == "2026-01-05")
    }

    @Test(
        "Given a malformed or impossible ISO date, when BingDay(isoString:) parses it, then it is nil",
        arguments: ["", "2026-1-5", "2026/01/05", "2026-13-01", "2026-02-30", "20260105"]
    )
    func rejectsBadISOString(_ value: String) {
        #expect(BingDay(isoString: value) == nil)
    }

    @Test("Given days across month and year boundaries, when they are sorted, then earlier days come first")
    func ordersChronologically() {
        let days = ["2027-01-01", "2026-12-31", "2026-02-01", "2026-01-31"].map(Fixture.day)
        #expect(days.sorted().map(\.isoString) == ["2026-01-31", "2026-02-01", "2026-12-31", "2027-01-01"])
    }

    @Test("Given a day, when it is encoded to JSON and decoded, then it is stored as an ISO string and comes back equal")
    func codableRoundTrip() throws {
        let day = Fixture.day("2026-12-10")
        let data = try JSONEncoder().encode([day])
        #expect(String(decoding: data, as: UTF8.self) == "[\"2026-12-10\"]")
        #expect(try JSONDecoder().decode([BingDay].self, from: data) == [day])
    }
}
