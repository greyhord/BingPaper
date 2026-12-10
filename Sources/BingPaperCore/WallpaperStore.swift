import Foundation

/// Keeps downloaded images in one folder as `<yyyy-MM-dd>_<market>.jpg`,
/// each with a `.json` file holding its title and links, and, once asked for,
/// a `.caption-<layout>.jpg` copy with the caption drawn on it.
public struct WallpaperStore: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func imageFileURL(for day: BingDay, market: BingMarket) -> URL {
        directory.appendingPathComponent("\(baseName(day, market)).jpg", isDirectory: false)
    }

    /// Where the copy with the caption drawn for one layout (`tag`) goes, next to the original.
    public func captionedImageFileURL(for day: BingDay, market: BingMarket, tag: String) -> URL {
        directory.appendingPathComponent("\(baseName(day, market)).caption-\(tag).jpg", isDirectory: false)
    }

    /// Deletes this day's other captioned copies, e.g. ones drawn for another screen or by an older version.
    public func removeCaptionedCopies(for day: BingDay, market: BingMarket, keeping kept: URL) {
        let prefix = "\(baseName(day, market)).caption"
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names where name.hasPrefix(prefix) && name.hasSuffix(".jpg") && name != kept.lastPathComponent {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(name, isDirectory: false))
        }
    }

    public func save(_ image: BingImage, imageData: Data, market: BingMarket) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try imageData.write(to: imageFileURL(for: image.day, market: market), options: .atomic)
        // Metadata goes last: an image only counts as stored once both files exist.
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(image).write(to: metadataFileURL(for: image.day, market: market), options: .atomic)
    }

    public func contains(_ day: BingDay, market: BingMarket) -> Bool {
        let files = FileManager.default
        return files.fileExists(atPath: imageFileURL(for: day, market: market).path)
            && files.fileExists(atPath: metadataFileURL(for: day, market: market).path)
    }

    public func image(for day: BingDay, market: BingMarket) -> BingImage? {
        guard contains(day, market: market),
              let data = try? Data(contentsOf: metadataFileURL(for: day, market: market))
        else { return nil }
        return try? JSONDecoder().decode(BingImage.self, from: data)
    }

    /// Stored days for this market, oldest first.
    public func days(market: BingMarket) -> [BingDay] {
        let suffix = "_\(market.code).json"
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names
            .filter { $0.hasSuffix(suffix) }
            .compactMap { BingDay(isoString: String($0.dropLast(suffix.count))) }
            .filter { contains($0, market: market) }
            .sorted()
    }

    private func metadataFileURL(for day: BingDay, market: BingMarket) -> URL {
        directory.appendingPathComponent("\(baseName(day, market)).json", isDirectory: false)
    }

    private func baseName(_ day: BingDay, _ market: BingMarket) -> String {
        "\(day.isoString)_\(market.code)"
    }
}
