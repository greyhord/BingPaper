import Foundation
import Testing
import BingPaperCore

@Suite("WallpaperStore")
struct WallpaperStoreTests {
    let sandbox = Sandbox()
    let enUS = BingMarket.market(code: "en-US")
    let jaJP = BingMarket.market(code: "ja-JP")

    @Test("Given a folder that does not exist yet, when WallpaperStore.save stores an image, then the folder is created and imageFileURL points to <date>_<market>.jpg holding the bytes")
    func saveCreatesImageFile() throws {
        let folder = sandbox.subdirectory("new/nested")
        let store = WallpaperStore(directory: folder)
        let day = Fixture.day("2026-12-10")

        try store.save(Fixture.image(day, "Fjord"), imageData: Data("jpeg".utf8), market: enUS)

        let file = store.imageFileURL(for: day, market: enUS)
        #expect(file.lastPathComponent == "2026-12-10_en-US.jpg")
        #expect(file.deletingLastPathComponent().path == folder.path)
        #expect(try Data(contentsOf: file) == Data("jpeg".utf8))
    }

    @Test("Given a saved image, when WallpaperStore.image(for:market:) reads it back, then it equals what was saved")
    func metadataRoundTrip() throws {
        let store = WallpaperStore(directory: sandbox.directory)
        let image = Fixture.image(Fixture.day("2026-12-10"), "Fjord")

        try store.save(image, imageData: Data("jpeg".utf8), market: enUS)

        #expect(store.image(for: image.day, market: enUS) == image)
        #expect(store.image(for: image.day, market: jaJP) == nil)
    }

    @Test("Given one saved day, when WallpaperStore.contains is asked, then it is true for that day and market only")
    func containsSavedDayOnly() throws {
        let store = WallpaperStore(directory: sandbox.directory)
        let day = Fixture.day("2026-12-10")

        try store.save(Fixture.image(day, "Fjord"), imageData: Data("jpeg".utf8), market: enUS)

        #expect(store.contains(day, market: enUS))
        #expect(!store.contains(Fixture.day("2026-12-09"), market: enUS))
        #expect(!store.contains(day, market: jaJP))
    }

    @Test("Given days saved out of order in two markets, when WallpaperStore.days(market:) lists one market, then it returns only that market's days in ascending order")
    func listsDaysPerMarketAscending() throws {
        let store = WallpaperStore(directory: sandbox.directory)
        for iso in ["2026-12-10", "2026-11-30", "2026-12-01"] {
            try store.save(Fixture.image(Fixture.day(iso), "Img"), imageData: Data(iso.utf8), market: enUS)
        }
        try store.save(Fixture.image(Fixture.day("2026-12-05"), "Other"), imageData: Data(), market: jaJP)

        #expect(store.days(market: enUS).map(\.isoString) == ["2026-11-30", "2026-12-01", "2026-12-10"])
        #expect(store.days(market: jaJP).map(\.isoString) == ["2026-12-05"])
    }

    @Test("Given a saved day, when WallpaperStore.captionedImageFileURL is asked for two layouts, then each is its own .jpg in the same folder, and files there do not add a day to days(market:)")
    func captionedFileIsSeparate() throws {
        let store = WallpaperStore(directory: sandbox.directory)
        let day = Fixture.day("2026-12-10")
        try store.save(Fixture.image(day, "Fjord"), imageData: Data("jpeg".utf8), market: enUS)

        let captioned = store.captionedImageFileURL(for: day, market: enUS, tag: "a")
        let other = store.captionedImageFileURL(for: day, market: enUS, tag: "b")
        try Data("captioned".utf8).write(to: captioned)
        try Data("other".utf8).write(to: other)

        #expect(captioned != store.imageFileURL(for: day, market: enUS))
        #expect(captioned != other)
        #expect(captioned.pathExtension == "jpg")
        #expect(captioned.deletingLastPathComponent().path == sandbox.directory.path)
        #expect(store.days(market: enUS) == [day])
        #expect(try Data(contentsOf: store.imageFileURL(for: day, market: enUS)) == Data("jpeg".utf8))
    }

    @Test("Given older captioned copies of a day (including the 1.0 .caption.jpg name) and a copy of another day, when WallpaperStore.removeCaptionedCopies keeps one, then only that copy of the day is left and the photo, its metadata and the other day stay")
    func removesOlderCaptionedCopies() throws {
        let store = WallpaperStore(directory: sandbox.directory)
        let day = Fixture.day("2026-12-10")
        let otherDay = Fixture.day("2026-12-09")
        try store.save(Fixture.image(day, "Fjord"), imageData: Data("jpeg".utf8), market: enUS)
        let legacy = sandbox.directory.appendingPathComponent("2026-12-10_en-US.caption.jpg")
        let older = store.captionedImageFileURL(for: day, market: enUS, tag: "old")
        let kept = store.captionedImageFileURL(for: day, market: enUS, tag: "new")
        let otherDays = store.captionedImageFileURL(for: otherDay, market: enUS, tag: "old")
        for file in [legacy, older, kept, otherDays] {
            try Data("x".utf8).write(to: file)
        }

        store.removeCaptionedCopies(for: day, market: enUS, keeping: kept)

        let files = FileManager.default
        #expect(!files.fileExists(atPath: legacy.path))
        #expect(!files.fileExists(atPath: older.path))
        #expect(files.fileExists(atPath: kept.path))
        #expect(files.fileExists(atPath: otherDays.path))
        #expect(store.contains(day, market: enUS))
    }

    @Test("Given a folder that does not exist, when WallpaperStore.days(market:) lists it, then the list is empty")
    func missingFolderHasNoDays() {
        let store = WallpaperStore(directory: sandbox.subdirectory("missing"))
        #expect(store.days(market: enUS).isEmpty)
    }
}
