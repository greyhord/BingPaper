import Foundation
import Testing
import BingPaperCore

@Suite("WallpaperHistory")
struct WallpaperHistoryTests {
    let d1 = Fixture.day("2026-12-08")
    let d2 = Fixture.day("2026-12-09")
    let d3 = Fixture.day("2026-12-10")

    @Test("Given days out of order with a duplicate, when WallpaperHistory is created, then days are unique and ascending and latest is the newest")
    func sortsAndRemovesDuplicates() {
        let history = WallpaperHistory(days: [d3, d1, d2, d1])
        #expect(history.days == [d1, d2, d3])
        #expect(history.latest == d3)
    }

    @Test("Given days D1, D2, D3, when WallpaperHistory is asked about D2, then previous is D1 and next is D3")
    func neighboursOfMiddleDay() {
        let history = WallpaperHistory(days: [d1, d2, d3])
        #expect(history.previous(before: d2) == d1)
        #expect(history.next(after: d2) == d3)
    }

    @Test("Given days D1, D2, D3, when WallpaperHistory is asked for before the first or after the last, then there is none")
    func noNeighboursAtEnds() {
        let history = WallpaperHistory(days: [d1, d2, d3])
        #expect(history.previous(before: d1) == nil)
        #expect(history.next(after: d3) == nil)
    }

    @Test("Given a day that is not in the history, when WallpaperHistory is asked about it, then it returns the nearest earlier and later days")
    func neighboursOfMissingDay() {
        let history = WallpaperHistory(days: [d1, d3])
        #expect(history.previous(before: d2) == d1)
        #expect(history.next(after: d2) == d3)
        #expect(!history.contains(d2))
        #expect(history.contains(d3))
    }

    @Test("Given no days, when WallpaperHistory is asked for the latest, then there is none")
    func emptyHistory() {
        let history = WallpaperHistory(days: [])
        #expect(history.latest == nil)
        #expect(history.days.isEmpty)
    }
}
