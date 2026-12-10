import Foundation
import Testing
import BingPaperCore

@Suite("WallpaperSync")
struct WallpaperSyncTests {
    let sandbox = Sandbox()
    let market = BingMarket.market(code: "en-US")
    let dec9 = Fixture.day("2026-12-09")
    let dec10 = Fixture.day("2026-12-10")

    var store: WallpaperStore { WallpaperStore(directory: sandbox.directory) }

    func twoDayArchive() -> StubFetcher {
        StubFetcher(archive: .success(Fixture.archive([
            Fixture.entry("20261210", "Fjord"),
            Fixture.entry("20261209", "Dunes"),
        ])))
    }

    @Test("Given an empty store and an archive with two images, when WallpaperSync.run runs, then both 4K images are saved and reported in ascending order")
    func downloadsNewImages() async throws {
        let fetcher = twoDayArchive()

        let result = try await WallpaperSync(fetcher: fetcher, store: store).run(market: market)

        #expect(result.saved == [dec9, dec10])
        #expect(result.failed.isEmpty)
        #expect(try Data(contentsOf: store.imageFileURL(for: dec10, market: market)) == StubFetcher.body(for: Fixture.uhdURL("Fjord")))
        #expect(try Data(contentsOf: store.imageFileURL(for: dec9, market: market)) == StubFetcher.body(for: Fixture.uhdURL("Dunes")))
        #expect(store.image(for: dec10, market: market)?.title == "Fjord title")
    }

    @Test("Given the market ja-JP, when WallpaperSync.run runs, then the archive request asks for ja-JP and the images are stored under ja-JP")
    func usesMarket() async throws {
        let fetcher = twoDayArchive()
        let jaJP = BingMarket.market(code: "ja-JP")

        _ = try await WallpaperSync(fetcher: fetcher, store: store).run(market: jaJP)

        #expect(fetcher.archiveRequests.count == 1)
        #expect(fetcher.archiveRequests.first?.queryDictionary["mkt"] == "ja-JP")
        #expect(store.days(market: jaJP) == [dec9, dec10])
        #expect(store.days(market: market).isEmpty)
    }

    @Test("Given the store already has one of the days, when WallpaperSync.run runs, then that image is not downloaded again and only the new day is saved")
    func skipsDaysAlreadyStored() async throws {
        try store.save(Fixture.image(dec9, "Dunes"), imageData: Data("old".utf8), market: market)
        let fetcher = twoDayArchive()

        let result = try await WallpaperSync(fetcher: fetcher, store: store).run(market: market)

        #expect(result.saved == [dec10])
        #expect(!fetcher.requests.contains(Fixture.uhdURL("Dunes")))
        #expect(!fetcher.requests.contains(Fixture.standardURL("Dunes")))
        #expect(try Data(contentsOf: store.imageFileURL(for: dec9, market: market)) == Data("old".utf8))
    }

    @Test("Given the 4K download fails, when WallpaperSync.run runs, then the standard-resolution image is saved instead")
    func fallsBackToStandardResolution() async throws {
        let fetcher = twoDayArchive()
        fetcher.failingURLs = [Fixture.uhdURL("Fjord")]

        let result = try await WallpaperSync(fetcher: fetcher, store: store).run(market: market)

        #expect(result.saved == [dec9, dec10])
        #expect(try Data(contentsOf: store.imageFileURL(for: dec10, market: market)) == StubFetcher.body(for: Fixture.standardURL("Fjord")))
    }

    @Test("Given both downloads fail for one day, when WallpaperSync.run runs, then the other day is saved and the failed day is reported but not stored")
    func reportsFailedDays() async throws {
        let fetcher = twoDayArchive()
        fetcher.failingURLs = [Fixture.uhdURL("Fjord"), Fixture.standardURL("Fjord")]

        let result = try await WallpaperSync(fetcher: fetcher, store: store).run(market: market)

        #expect(result.saved == [dec9])
        #expect(result.failed == [dec10])
        #expect(!store.contains(dec10, market: market))
    }

    @Test("Given the archive request fails, when WallpaperSync.run runs, then it throws and nothing is stored")
    func archiveFailureThrows() async {
        let fetcher = StubFetcher(archive: .failure(URLError(.notConnectedToInternet)))

        await #expect(throws: (any Error).self) {
            try await WallpaperSync(fetcher: fetcher, store: store).run(market: market)
        }
        #expect(store.days(market: market).isEmpty)
    }
}
