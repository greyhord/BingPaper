import Foundation
import Observation

/// Puts an image file on the desktop. The app sets it on every screen.
@MainActor
public protocol WallpaperSetting {
    func setWallpaper(_ fileURL: URL) throws
}

/// What the menu shows and does: the day on screen, stepping between days,
/// downloading new images and switching the wallpaper.
@MainActor
@Observable
public final class AppModel {
    public private(set) var currentDay: BingDay?
    public private(set) var currentImage: BingImage?
    public private(set) var isRefreshing = false
    public private(set) var lastError: String?
    public private(set) var market: BingMarket
    public private(set) var storageDirectory: URL

    public var changesWallpaperAutomatically: Bool {
        didSet { settings.changesWallpaperAutomatically = changesWallpaperAutomatically }
    }

    /// Draw the title and description on the wallpaper. Changing it sets the current day again.
    public var showsCaption: Bool {
        didSet {
            guard showsCaption != oldValue else { return }
            settings.showsCaption = showsCaption
            applyCurrent()
        }
    }

    private var history = WallpaperHistory(days: [])

    private let settings: AppSettings
    private let fetcher: any HTTPFetching
    private let wallpaperSetter: any WallpaperSetting
    private let screenSize: () -> CGSize?

    /// `screenSize` gives the screen the caption is laid out for, in points (`nil`: unknown).
    public init(
        settings: AppSettings,
        fetcher: any HTTPFetching,
        wallpaperSetter: any WallpaperSetting,
        screenSize: @escaping () -> CGSize? = { nil }
    ) {
        self.settings = settings
        self.fetcher = fetcher
        self.wallpaperSetter = wallpaperSetter
        self.screenSize = screenSize
        market = settings.market
        storageDirectory = settings.storageDirectory
        changesWallpaperAutomatically = settings.changesWallpaperAutomatically
        showsCaption = settings.showsCaption
    }

    public var currentImageFileURL: URL? {
        currentDay.map { store.imageFileURL(for: $0, market: market) }
    }

    public var latestDay: BingDay? { history.latest }

    public var canGoPrevious: Bool {
        currentDay.flatMap(history.previous(before:)) != nil
    }

    public var canGoNext: Bool {
        currentDay.flatMap(history.next(after:)) != nil
    }

    /// Shows what is already stored: the day shown last time, else the newest. Leaves the wallpaper alone.
    public func load() {
        reloadHistory()
        if let saved = settings.lastShownDay, history.contains(saved) {
            show(saved, apply: false)
        } else if let latest = history.latest {
            show(latest, apply: false)
        } else {
            currentDay = nil
            currentImage = nil
        }
    }

    /// Downloads new images; with auto-change on, a newer image becomes the wallpaper.
    public func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        let market = self.market
        let directory = self.storageDirectory

        do {
            let result = try await WallpaperSync(fetcher: fetcher, store: store).run(market: market)
            lastError = result.failed.isEmpty
                ? nil
                : "Could not download the image for \(result.failed.map(\.isoString).joined(separator: ", "))."
        } catch {
            lastError = "Could not reach Bing: \(error.localizedDescription)"
        }
        isRefreshing = false

        // The region or folder changed while downloading: start over for the new one.
        guard market == self.market, directory == self.storageDirectory else {
            await refresh()
            return
        }
        reloadHistory()
        showNewestIfNeeded()
    }

    public func showPrevious() {
        guard let day = currentDay.flatMap(history.previous(before:)) else { return }
        show(day, apply: true)
    }

    public func showNext() {
        guard let day = currentDay.flatMap(history.next(after:)) else { return }
        show(day, apply: true)
    }

    public func showLatest() {
        guard let day = history.latest else { return }
        show(day, apply: true)
    }

    public func applyCurrent() {
        guard let day = currentDay else { return }
        setWallpaper(for: day)
    }

    public func selectMarket(_ newMarket: BingMarket) async {
        guard newMarket != market else { return }
        market = newMarket
        settings.market = newMarket
        await startOver()
    }

    public func selectStorageDirectory(_ directory: URL) async {
        guard directory != storageDirectory else { return }
        storageDirectory = directory
        settings.storageDirectory = directory
        await startOver()
    }

    // MARK: - Private

    private var store: WallpaperStore { WallpaperStore(directory: storageDirectory) }

    private func startOver() async {
        currentDay = nil
        currentImage = nil
        reloadHistory()
        showNewestIfNeeded()
        await refresh()
    }

    private func reloadHistory() {
        history = WallpaperHistory(days: store.days(market: market))
    }

    private func showNewestIfNeeded() {
        guard let latest = history.latest else { return }
        if let current = currentDay {
            if changesWallpaperAutomatically, latest > current {
                show(latest, apply: true)
            }
        } else {
            show(latest, apply: changesWallpaperAutomatically)
        }
    }

    private func show(_ day: BingDay, apply shouldApply: Bool) {
        currentDay = day
        currentImage = store.image(for: day, market: market)
        settings.lastShownDay = day
        if shouldApply {
            setWallpaper(for: day)
        }
    }

    private func setWallpaper(for day: BingDay) {
        do {
            try wallpaperSetter.setWallpaper(wallpaperFile(for: day))
        } catch {
            lastError = "Could not set the wallpaper: \(error.localizedDescription)"
        }
    }

    /// The original photo, or with the caption on, its copy with the description drawn for
    /// the current screen (drawn once per screen, then reused).
    /// If the caption cannot be drawn, the original is used and lastError says why.
    private func wallpaperFile(for day: BingDay) -> URL {
        let original = store.imageFileURL(for: day, market: market)
        guard showsCaption, let image = store.image(for: day, market: market), !image.caption.isEmpty else {
            return original
        }

        let screen = screenSize()
        let captioned = store.captionedImageFileURL(for: day, market: market, tag: CaptionRenderer.cacheTag(screenSize: screen))
        if FileManager.default.fileExists(atPath: captioned.path) {
            return captioned
        }
        do {
            let data = try CaptionRenderer.render(
                imageData: try Data(contentsOf: original),
                text: image.caption,
                screenSize: screen
            )
            try data.write(to: captioned, options: .atomic)
            store.removeCaptionedCopies(for: day, market: market, keeping: captioned)
            return captioned
        } catch {
            lastError = "Could not add the caption: \(error.localizedDescription)"
            return original
        }
    }
}
