import Foundation
import Testing
import BingPaperCore

@Suite("BingAPI")
struct BingAPITests {
    @Test("Given market en-US, when BingAPI.archiveURL(market:count:) builds the URL for 8 images, then it asks the Bing archive for 8 images from today in en-US")
    func archiveURLForMarket() {
        let url = BingAPI.archiveURL(market: .market(code: "en-US"), count: 8)
        #expect(url.scheme == "https")
        #expect(url.host == "www.bing.com")
        #expect(url.path == "/HpImageArchive.aspx")
        #expect(url.queryDictionary == ["format": "js", "idx": "0", "n": "8", "mkt": "en-US"])
    }

    @Test("Given the automatic market, when BingAPI.archiveURL builds the URL, then it has no mkt parameter so Bing picks the region")
    func archiveURLForAutomaticMarket() {
        let url = BingAPI.archiveURL(market: .automatic, count: 8)
        #expect(url.queryDictionary == ["format": "js", "idx": "0", "n": "8"])
    }

    @Test("Given an archive response with two images, when BingAPI.parseArchive reads it, then both come back with day, texts, link, 4K URL and standard URL")
    func parsesArchive() throws {
        let data = Fixture.archive([Fixture.entry("20261210", "Fjord"), Fixture.entry("20261209", "Dunes")])
        let images = try BingAPI.parseArchive(data)
        #expect(Set(images.map(\.day)) == [Fixture.day("2026-12-10"), Fixture.day("2026-12-09")])

        let fjord = try #require(images.first { $0.day == Fixture.day("2026-12-10") })
        #expect(fjord.title == "Fjord title")
        #expect(fjord.copyright == "Fjord Lake, Somewhere (© Photographer/Agency)")
        #expect(fjord.copyrightLink == URL(string: "https://www.bing.com/search?q=Fjord"))
        #expect(fjord.imageURL == Fixture.uhdURL("Fjord"))
        #expect(fjord.fallbackImageURL == Fixture.standardURL("Fjord"))
    }

    @Test("Given an image without urlbase, when BingAPI.parseArchive reads it, then both image URLs are the standard url")
    func missingURLBaseUsesStandardURL() throws {
        var entry = Fixture.entry("20261210", "Fjord")
        entry["urlbase"] = nil
        let image = try #require(try BingAPI.parseArchive(Fixture.archive([entry])).first)
        #expect(image.imageURL == Fixture.standardURL("Fjord"))
        #expect(image.fallbackImageURL == Fixture.standardURL("Fjord"))
    }

    @Test(
        "Given an image whose copyrightlink is not a web link, when BingAPI.parseArchive reads it, then copyrightLink is nil",
        arguments: ["javascript:void(0)", ""]
    )
    func nonWebCopyrightLinkIsDropped(_ link: String) throws {
        var entry = Fixture.entry("20261210", "Fjord")
        entry["copyrightlink"] = link
        let image = try #require(try BingAPI.parseArchive(Fixture.archive([entry])).first)
        #expect(image.copyrightLink == nil)
    }

    @Test("Given an image with an empty or missing title, when BingAPI.parseArchive reads it, then the title is the copyright text")
    func missingTitleUsesCopyright() throws {
        var empty = Fixture.entry("20261210", "Fjord")
        empty["title"] = ""
        var missing = Fixture.entry("20261209", "Dunes")
        missing["title"] = nil
        let images = try BingAPI.parseArchive(Fixture.archive([empty, missing]))
        #expect(images.first { $0.day == Fixture.day("2026-12-10") }?.title == "Fjord Lake, Somewhere (© Photographer/Agency)")
        #expect(images.first { $0.day == Fixture.day("2026-12-09") }?.title == "Dunes Lake, Somewhere (© Photographer/Agency)")
    }

    @Test("Given an image with an invalid startdate next to a valid one, when BingAPI.parseArchive reads them, then only the valid one is returned")
    func skipsInvalidStartDate() throws {
        let images = try BingAPI.parseArchive(Fixture.archive([
            Fixture.entry("2026xx10", "Broken"),
            Fixture.entry("20261209", "Dunes"),
        ]))
        #expect(images.map(\.day) == [Fixture.day("2026-12-09")])
    }

    @Test(
        "Given a response that is not Bing archive JSON, when BingAPI.parseArchive reads it, then it throws",
        arguments: ["", "<html></html>", "{\"foo\":1}"]
    )
    func malformedResponseThrows(_ body: String) {
        #expect(throws: (any Error).self) {
            try BingAPI.parseArchive(Data(body.utf8))
        }
    }
}
