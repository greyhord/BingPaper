import BingPaperCore
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A private temp folder and UserDefaults domain, removed when the sandbox is released.
final class Sandbox {
    let directory: URL
    let defaults: UserDefaults
    private let suiteName: String

    init() {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BingPaperTests-\(UUID().uuidString)", isDirectory: true)
        suiteName = "BingPaperTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    func subdirectory(_ path: String) -> URL {
        directory.appendingPathComponent(path, isDirectory: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
        defaults.removePersistentDomain(forName: suiteName)
    }
}

/// Answers archive requests with a canned response and image requests with
/// bytes derived from the URL, and records every request it gets.
final class StubFetcher: HTTPFetching, @unchecked Sendable {
    private let lock = NSLock()
    private var _archive: Result<Data, Error>
    private var _failingURLs: Set<URL> = []
    private var _requests: [URL] = []

    init(archive: Result<Data, Error>) {
        _archive = archive
    }

    var archive: Result<Data, Error> {
        get { lock.withLock { _archive } }
        set { lock.withLock { _archive = newValue } }
    }

    var failingURLs: Set<URL> {
        get { lock.withLock { _failingURLs } }
        set { lock.withLock { _failingURLs = newValue } }
    }

    var requests: [URL] { lock.withLock { _requests } }

    var archiveRequests: [URL] { requests.filter { $0.path.contains("HpImageArchive") } }

    static func body(for url: URL) -> Data { Data("image:\(url.absoluteString)".utf8) }

    func data(from url: URL) async throws -> Data {
        lock.withLock { _requests.append(url) }
        if url.path.contains("HpImageArchive") {
            return try archive.get()
        }
        if failingURLs.contains(url) {
            throw URLError(.badServerResponse)
        }
        return Self.body(for: url)
    }
}

@MainActor
final class RecordingWallpaperSetter: WallpaperSetting {
    private(set) var applied: [URL] = []
    var error: Error?

    func setWallpaper(_ fileURL: URL) throws {
        if let error { throw error }
        applied.append(fileURL)
    }
}

/// Bing archive responses shaped like the real HpImageArchive.aspx JSON.
enum Fixture {
    static func day(_ iso: String) -> BingDay { BingDay(isoString: iso)! }

    static func entry(_ startdate: String, _ name: String) -> [String: Any] {
        [
            "startdate": startdate,
            "fullstartdate": "\(startdate)0800",
            "url": "/th?id=OHR.\(name)_EN-US123_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp",
            "urlbase": "/th?id=OHR.\(name)_EN-US123",
            "copyright": "\(name) Lake, Somewhere (© Photographer/Agency)",
            "copyrightlink": "https://www.bing.com/search?q=\(name)",
            "title": "\(name) title",
            "hsh": "0123456789abcdef",
        ]
    }

    static func entry(_ day: BingDay, _ name: String) -> [String: Any] {
        entry(day.isoString.replacingOccurrences(of: "-", with: ""), name)
    }

    static func archive(_ entries: [[String: Any]]) -> Data {
        try! JSONSerialization.data(withJSONObject: ["images": entries, "tooltips": ["loading": "Loading..."]])
    }

    static func uhdURL(_ name: String) -> URL {
        URL(string: "https://www.bing.com/th?id=OHR.\(name)_EN-US123_UHD.jpg")!
    }

    static func standardURL(_ name: String) -> URL {
        URL(string: "https://www.bing.com/th?id=OHR.\(name)_EN-US123_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp")!
    }

    static func image(_ day: BingDay, _ name: String) -> BingImage {
        BingImage(
            day: day,
            title: "\(name) title",
            copyright: "\(name) Lake, Somewhere (© Photographer/Agency)",
            copyrightLink: URL(string: "https://www.bing.com/search?q=\(name)"),
            imageURL: uhdURL(name),
            fallbackImageURL: standardURL(name)
        )
    }
}

/// Real JPEGs for tests that draw on images, and a way to look at their pixels.
enum TestImage {
    struct Pixels {
        let width: Int
        let height: Int
        /// RGBA, top row first.
        let rgba: [UInt8]

        /// The brightest red value in a region; `y` counts from the top.
        func maxRed(x: Range<Int>, y: Range<Int>) -> UInt8 {
            var result: UInt8 = 0
            for row in y {
                for column in x {
                    result = max(result, rgba[(row * width + column) * 4])
                }
            }
            return result
        }
    }

    static func solidJPEG(width: Int, height: Int, level: UInt8) -> Data {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        let value = CGFloat(level) / 255
        context.setFillColor(CGColor(srgbRed: value, green: value, blue: value, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let output = NSMutableData()
        let destination = CGImageDestinationCreateWithData(output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, context.makeImage()!, [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary)
        CGImageDestinationFinalize(destination)
        return output as Data
    }

    static func decode(_ data: Data) -> Pixels? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        let width = image.width
        let height = image.height
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = rgba.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? Pixels(width: width, height: height, rgba: rgba) : nil
    }
}

extension URL {
    var queryDictionary: [String: String] {
        let items = URLComponents(url: self, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { _, last in last })
    }
}
