import Foundation

/// BingPaper's preferences, kept in UserDefaults.
public struct AppSettings {
    private enum Key {
        static let market = "market"
        static let changesWallpaperAutomatically = "changesWallpaperAutomatically"
        static let showsCaption = "showsCaption"
        static let storageDirectory = "storageDirectory"
        static let lastShownDay = "lastShownDay"
    }

    private let defaults: UserDefaults
    private let defaultStorageDirectory: URL

    public init(
        defaults: UserDefaults = .standard,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) {
        self.defaults = defaults
        defaultStorageDirectory = homeDirectory.appendingPathComponent("Pictures/BingPaper", isDirectory: true)
    }

    public var market: BingMarket {
        get { defaults.string(forKey: Key.market).map(BingMarket.market(code:)) ?? .automatic }
        nonmutating set { defaults.set(newValue.code, forKey: Key.market) }
    }

    /// Set each new image of the day as the wallpaper as soon as it is downloaded.
    public var changesWallpaperAutomatically: Bool {
        get { defaults.object(forKey: Key.changesWallpaperAutomatically) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Key.changesWallpaperAutomatically) }
    }

    /// Draw the image's title and description in the wallpaper's bottom-right corner.
    public var showsCaption: Bool {
        get { defaults.bool(forKey: Key.showsCaption) }
        nonmutating set { defaults.set(newValue, forKey: Key.showsCaption) }
    }

    public var storageDirectory: URL {
        get {
            defaults.string(forKey: Key.storageDirectory)
                .map { URL(fileURLWithPath: $0, isDirectory: true) } ?? defaultStorageDirectory
        }
        nonmutating set { defaults.set(newValue.path, forKey: Key.storageDirectory) }
    }

    /// The day shown in the menu last time, restored on launch.
    public var lastShownDay: BingDay? {
        get { defaults.string(forKey: Key.lastShownDay).flatMap(BingDay.init(isoString:)) }
        nonmutating set { defaults.set(newValue?.isoString, forKey: Key.lastShownDay) }
    }
}
