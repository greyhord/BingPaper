import Foundation

public struct SyncResult: Equatable, Sendable {
    /// Days downloaded in this run, oldest first.
    public var saved: [BingDay]
    /// Days whose image could not be downloaded; they are retried next run.
    public var failed: [BingDay]

    public init(saved: [BingDay] = [], failed: [BingDay] = []) {
        self.saved = saved
        self.failed = failed
    }
}

/// Downloads the images Bing lists that are not stored yet.
public struct WallpaperSync: Sendable {
    private let fetcher: any HTTPFetching
    private let store: WallpaperStore
    private let imageCount: Int

    public init(fetcher: any HTTPFetching, store: WallpaperStore, imageCount: Int = 8) {
        self.fetcher = fetcher
        self.store = store
        self.imageCount = imageCount
    }

    /// Throws only when the list itself cannot be fetched or read.
    public func run(market: BingMarket) async throws -> SyncResult {
        let listing = try await fetcher.data(from: BingAPI.archiveURL(market: market, count: imageCount))
        let images = try BingAPI.parseArchive(listing).sorted { $0.day < $1.day }

        var result = SyncResult()
        for image in images where !store.contains(image.day, market: market) {
            do {
                let data = try await download(image)
                try store.save(image, imageData: data, market: market)
                result.saved.append(image.day)
            } catch {
                result.failed.append(image.day)
            }
        }
        return result
    }

    private func download(_ image: BingImage) async throws -> Data {
        do {
            return try await fetcher.data(from: image.imageURL)
        } catch {
            guard image.fallbackImageURL != image.imageURL else { throw error }
            return try await fetcher.data(from: image.fallbackImageURL)
        }
    }
}
