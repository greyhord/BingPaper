import Foundation
import Testing
import BingPaperCore

@Suite("AppModel")
@MainActor
struct AppModelTests {
    let sandbox = Sandbox()
    let setter = RecordingWallpaperSetter()
    let d1 = Fixture.day("2026-12-08")
    let d2 = Fixture.day("2026-12-09")
    let d3 = Fixture.day("2026-12-10")

    var settings: AppSettings { AppSettings(defaults: sandbox.defaults, homeDirectory: sandbox.directory) }

    func store() -> WallpaperStore {
        WallpaperStore(directory: settings.storageDirectory)
    }

    func seed(_ days: BingDay..., market: BingMarket = .automatic, in directory: URL? = nil) throws {
        let store = WallpaperStore(directory: directory ?? settings.storageDirectory)
        for day in days {
            try store.save(Fixture.image(day, "Img\(day.isoString)"), imageData: Data(day.isoString.utf8), market: market)
        }
    }

    /// Seeds real 1600×900 JPEGs, for tests that draw captions.
    func seedPhotos(_ days: BingDay...) throws {
        for day in days {
            try store().save(
                Fixture.image(day, "Img\(day.isoString)"),
                imageData: TestImage.solidJPEG(width: 1600, height: 900, level: 40),
                market: .automatic
            )
        }
    }

    func captionedURL(_ day: BingDay, screen: CGSize? = nil) -> URL {
        store().captionedImageFileURL(for: day, market: .automatic, tag: CaptionRenderer.cacheTag(screenSize: screen))
    }

    func fileURL(_ day: BingDay, market: BingMarket = .automatic) -> URL {
        store().imageFileURL(for: day, market: market)
    }

    func makeModel(
        archive: Result<Data, Error> = .success(Fixture.archive([])),
        screen: CGSize? = nil
    ) -> (AppModel, StubFetcher) {
        let fetcher = StubFetcher(archive: archive)
        let model = AppModel(settings: settings, fetcher: fetcher, wallpaperSetter: setter, screenSize: { screen })
        return (model, fetcher)
    }

    // MARK: load()

    @Test("Given saved days D1, D2, D3 and nothing shown before, when AppModel.load runs, then D3 is shown without changing the wallpaper")
    func loadShowsLatest() throws {
        try seed(d1, d2, d3)
        let (model, _) = makeModel()

        model.load()

        #expect(model.currentDay == d3)
        #expect(model.currentImage?.day == d3)
        #expect(model.currentImageFileURL == fileURL(d3))
        #expect(model.latestDay == d3)
        #expect(model.canGoPrevious)
        #expect(!model.canGoNext)
        #expect(setter.applied.isEmpty)
    }

    @Test("Given D2 was the last day shown, when AppModel.load runs, then D2 is shown again")
    func loadRestoresLastShownDay() throws {
        try seed(d1, d2, d3)
        settings.lastShownDay = d2
        let (model, _) = makeModel()

        model.load()

        #expect(model.currentDay == d2)
        #expect(model.canGoPrevious)
        #expect(model.canGoNext)
    }

    @Test("Given no saved images, when AppModel.load runs, then nothing is shown and there is nowhere to navigate")
    func loadWithEmptyStore() {
        let (model, _) = makeModel()

        model.load()

        #expect(model.currentDay == nil)
        #expect(model.currentImage == nil)
        #expect(model.currentImageFileURL == nil)
        #expect(!model.canGoPrevious)
        #expect(!model.canGoNext)
    }

    // MARK: navigation

    @Test("Given D3 is shown, when AppModel.showPrevious runs, then D2 is shown, set as wallpaper and remembered")
    func showPreviousAppliesWallpaper() throws {
        try seed(d1, d2, d3)
        let (model, _) = makeModel()
        model.load()

        model.showPrevious()

        #expect(model.currentDay == d2)
        #expect(setter.applied == [fileURL(d2)])
        #expect(settings.lastShownDay == d2)
        #expect(model.canGoNext)
    }

    @Test("Given D1 is shown, when AppModel.showNext runs, then D2 is shown and set as wallpaper")
    func showNextAppliesWallpaper() throws {
        try seed(d1, d2, d3)
        settings.lastShownDay = d1
        let (model, _) = makeModel()
        model.load()

        model.showNext()

        #expect(model.currentDay == d2)
        #expect(setter.applied == [fileURL(d2)])
    }

    @Test("Given the first or last day is shown, when AppModel.showPrevious or showNext goes past the end, then nothing changes")
    func navigationStopsAtEnds() throws {
        try seed(d1, d2)
        settings.lastShownDay = d1
        let (model, _) = makeModel()
        model.load()

        model.showPrevious()
        #expect(model.currentDay == d1)
        #expect(!model.canGoPrevious)

        model.showNext()
        model.showNext()
        #expect(model.currentDay == d2)
        #expect(!model.canGoNext)
        #expect(setter.applied == [fileURL(d2)])
    }

    @Test("Given D1 is shown, when AppModel.showLatest runs, then D3 is shown and set as wallpaper")
    func showLatestAppliesWallpaper() throws {
        try seed(d1, d2, d3)
        settings.lastShownDay = d1
        let (model, _) = makeModel()
        model.load()

        model.showLatest()

        #expect(model.currentDay == d3)
        #expect(setter.applied == [fileURL(d3)])
    }

    @Test("Given D2 is shown, when AppModel.applyCurrent runs, then D2 is set as wallpaper")
    func applyCurrentSetsWallpaper() throws {
        try seed(d1, d2)
        let (model, _) = makeModel()
        model.load()

        model.applyCurrent()

        #expect(setter.applied == [fileURL(d2)])
    }

    @Test("Given setting the wallpaper fails, when AppModel.showPrevious runs, then lastError explains it")
    func wallpaperFailureIsReported() throws {
        try seed(d1, d2)
        setter.error = URLError(.cannotWriteToFile)
        let (model, _) = makeModel()
        model.load()

        model.showPrevious()

        #expect(model.currentDay == d1)
        #expect(model.lastError != nil)
    }

    // MARK: refresh()

    @Test("Given auto-change is on and D1 is shown, when AppModel.refresh downloads D2, then D2 is shown and set as wallpaper")
    func refreshWithAutoChangeAppliesNewDay() async throws {
        try seed(d1)
        let (model, _) = makeModel(archive: .success(Fixture.archive([Fixture.entry(d2, "New"), Fixture.entry(d1, "Old")])))
        model.load()

        await model.refresh()

        #expect(model.currentDay == d2)
        #expect(setter.applied == [fileURL(d2)])
        #expect(model.lastError == nil)
        #expect(!model.isRefreshing)
    }

    @Test("Given auto-change is off and D1 is shown, when AppModel.refresh downloads D2, then D1 stays, the wallpaper is untouched and D2 is reachable with next")
    func refreshWithoutAutoChangeKeepsCurrentDay() async throws {
        try seed(d1)
        settings.changesWallpaperAutomatically = false
        let (model, _) = makeModel(archive: .success(Fixture.archive([Fixture.entry(d2, "New")])))
        model.load()

        await model.refresh()

        #expect(model.currentDay == d1)
        #expect(setter.applied.isEmpty)
        #expect(model.canGoNext)
        #expect(model.latestDay == d2)
    }

    @Test("Given an empty store and auto-change off, when AppModel.refresh downloads D1, then D1 is shown but not set as wallpaper")
    func refreshFillsEmptyStoreWithoutApplying() async {
        settings.changesWallpaperAutomatically = false
        let (model, _) = makeModel(archive: .success(Fixture.archive([Fixture.entry(d1, "First")])))
        model.load()

        await model.refresh()

        #expect(model.currentDay == d1)
        #expect(setter.applied.isEmpty)
    }

    @Test("Given the archive request fails, when AppModel.refresh runs, then lastError is set and D1 stays; a later successful refresh clears lastError")
    func refreshFailureIsReportedThenCleared() async throws {
        try seed(d1)
        let (model, fetcher) = makeModel(archive: .failure(URLError(.notConnectedToInternet)))
        model.load()

        await model.refresh()
        #expect(model.lastError != nil)
        #expect(model.currentDay == d1)

        fetcher.archive = .success(Fixture.archive([]))
        await model.refresh()
        #expect(model.lastError == nil)
    }

    // MARK: settings

    @Test("Given auto-change is on, when AppModel.changesWallpaperAutomatically is turned off, then AppSettings stores it")
    func autoChangeTogglePersists() {
        let (model, _) = makeModel()
        #expect(model.changesWallpaperAutomatically)

        model.changesWallpaperAutomatically = false

        #expect(!settings.changesWallpaperAutomatically)
    }

    // MARK: caption

    @Test("Given the caption is on and D2 is shown, when AppModel.showPrevious sets D1, then the wallpaper is D1 with only its description (no credit) drawn for the current screen, and the preview stays on the original")
    func captionedWallpaper() throws {
        let screen = CGSize(width: 320, height: 180)
        try seedPhotos(d1, d2)
        settings.showsCaption = true
        let (model, _) = makeModel(screen: screen)
        model.load()

        model.showPrevious()

        #expect(setter.applied == [captionedURL(d1, screen: screen)])
        let expected = try CaptionRenderer.render(
            imageData: try Data(contentsOf: fileURL(d1)),
            text: "Img2026-12-08 Lake, Somewhere",
            screenSize: screen
        )
        #expect(try Data(contentsOf: captionedURL(d1, screen: screen)) == expected)
        #expect(model.currentImageFileURL == fileURL(d1))
        #expect(model.lastError == nil)
    }

    @Test("Given an older captioned copy of D1, when AppModel.showPrevious sets D1 with the caption on, then the older copy is deleted")
    func olderCaptionedCopyIsRemoved() throws {
        try seedPhotos(d1, d2)
        let older = store().captionedImageFileURL(for: d1, market: .automatic, tag: "older")
        try Data("old".utf8).write(to: older)
        settings.showsCaption = true
        let (model, _) = makeModel()
        model.load()

        model.showPrevious()

        #expect(setter.applied == [captionedURL(d1)])
        #expect(!FileManager.default.fileExists(atPath: older.path))
    }

    @Test("Given D2 is shown with the caption off, when AppModel.showsCaption is turned on and then off, then each change is stored and D2 is set again with and then without the caption")
    func togglingCaptionReappliesWallpaper() throws {
        try seedPhotos(d1, d2)
        let (model, _) = makeModel()
        model.load()
        #expect(!model.showsCaption)

        model.showsCaption = true
        #expect(settings.showsCaption)
        model.showsCaption = false
        #expect(!settings.showsCaption)

        #expect(setter.applied == [captionedURL(d2), fileURL(d2)])
    }

    @Test("Given the caption is on but the stored photo is not a readable image, when AppModel.applyCurrent runs, then the original file is set and lastError explains the caption problem")
    func captionFailureFallsBackToOriginal() throws {
        try seed(d1)
        settings.showsCaption = true
        let (model, _) = makeModel()
        model.load()

        model.applyCurrent()

        #expect(setter.applied == [fileURL(d1)])
        #expect(model.lastError != nil)
    }

    @Test("Given D1 is shown for the automatic region, when AppModel.selectMarket switches to ja-JP, then the region is stored, ja-JP images are downloaded and the newest one is set as wallpaper")
    func selectMarketSwitchesRegion() async throws {
        try seed(d1)
        let jaJP = BingMarket.market(code: "ja-JP")
        let (model, fetcher) = makeModel(archive: .success(Fixture.archive([Fixture.entry(d2, "Tokyo")])))
        model.load()

        await model.selectMarket(jaJP)

        #expect(model.market == jaJP)
        #expect(settings.market == jaJP)
        #expect(fetcher.archiveRequests.last?.queryDictionary["mkt"] == "ja-JP")
        #expect(model.currentDay == d2)
        #expect(setter.applied == [fileURL(d2, market: jaJP)])
    }

    @Test("Given another folder that already holds D3, when AppModel.selectStorageDirectory picks it, then the folder is stored and D3 is shown")
    func selectStorageDirectorySwitchesFolder() async throws {
        let other = sandbox.subdirectory("Other")
        try seed(d3, in: other)
        let (model, _) = makeModel()
        model.load()

        await model.selectStorageDirectory(other)

        #expect(model.storageDirectory.path == other.path)
        #expect(settings.storageDirectory.path == other.path)
        #expect(model.currentDay == d3)
        #expect(model.currentImageFileURL == WallpaperStore(directory: other).imageFileURL(for: d3, market: .automatic))
    }
}
