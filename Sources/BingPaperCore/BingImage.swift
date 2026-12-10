import Foundation

/// One Bing image of the day and what BingPaper keeps about it.
public struct BingImage: Hashable, Sendable, Codable {
    public let day: BingDay
    public let title: String
    /// Description and photographer, e.g. "Lake Bled, Slovenia (© Photographer/Agency)".
    public let copyright: String
    /// Bing search page about the image, when Bing gives a web link.
    public let copyrightLink: URL?
    /// The 4K (UHD) image.
    public let imageURL: URL
    /// The 1920×1080 image, used when the 4K one cannot be downloaded.
    public let fallbackImageURL: URL

    public init(day: BingDay, title: String, copyright: String, copyrightLink: URL?, imageURL: URL, fallbackImageURL: URL) {
        self.day = day
        self.title = title
        self.copyright = copyright
        self.copyrightLink = copyrightLink
        self.imageURL = imageURL
        self.fallbackImageURL = fallbackImageURL
    }
}
