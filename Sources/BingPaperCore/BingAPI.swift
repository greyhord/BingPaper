import Foundation

/// Bing's image archive endpoint (`HpImageArchive.aspx`), the one Bing's own page uses.
public enum BingAPI {
    static let site = "https://www.bing.com"

    /// URL listing the last `count` images (Bing returns at most 8), newest first.
    public static func archiveURL(market: BingMarket, count: Int = 8) -> URL {
        var components = URLComponents(string: "\(site)/HpImageArchive.aspx")!
        components.queryItems = [
            URLQueryItem(name: "format", value: "js"),
            URLQueryItem(name: "idx", value: "0"),
            URLQueryItem(name: "n", value: String(count)),
        ]
        if let mkt = market.queryValue {
            components.queryItems?.append(URLQueryItem(name: "mkt", value: mkt))
        }
        return components.url!
    }

    /// Reads an archive response. Entries with an unreadable date or URL are skipped.
    public static func parseArchive(_ data: Data) throws -> [BingImage] {
        try JSONDecoder().decode(Archive.self, from: data).images.compactMap(\.image)
    }

    private struct Archive: Decodable {
        let images: [Entry]
    }

    private struct Entry: Decodable {
        let startdate: String
        let url: String
        let urlbase: String?
        let copyright: String?
        let copyrightlink: String?
        let title: String?

        var image: BingImage? {
            guard let day = BingDay(bingStartDate: startdate),
                  let standard = BingAPI.absoluteURL(url)
            else { return nil }
            let uhd = urlbase.flatMap { BingAPI.absoluteURL($0 + "_UHD.jpg") } ?? standard
            let copyright = copyright ?? ""
            let title = (title?.isEmpty == false ? title : nil) ?? copyright
            return BingImage(
                day: day,
                title: title,
                copyright: copyright,
                copyrightLink: copyrightlink.flatMap(BingAPI.webURL),
                imageURL: uhd,
                fallbackImageURL: standard
            )
        }
    }

    private static func absoluteURL(_ path: String) -> URL? {
        if path.hasPrefix("http://") || path.hasPrefix("https://") {
            return URL(string: path)
        }
        return URL(string: site + (path.hasPrefix("/") ? path : "/" + path))
    }

    private static func webURL(_ text: String) -> URL? {
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http", url.host != nil
        else { return nil }
        return url
    }
}
