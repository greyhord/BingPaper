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

extension BingImage {
    /// What the photo shows, without the credit, e.g. "Fallow deer at dawn, Cheshire, England".
    public var caption: String {
        let text = splitCredit.text
        return text.isEmpty && !hasPlaceholderTitle ? title : text
    }

    /// The photo credit, e.g. "© Ben Hall/Nature Picture Library", when Bing gives one.
    public var credit: String? { splitCredit.credit }

    /// Bing's title when it is a real one; Bing often sends just "Info", and then this is the caption.
    public var headline: String {
        hasPlaceholderTitle ? caption : title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasPlaceholderTitle: Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty
            || trimmed.caseInsensitiveCompare("Info") == .orderedSame
            || trimmed == copyright.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Bing writes "Description (© Credit)", in some regions with full-width brackets.
    private var splitCredit: (text: String, credit: String?) {
        let text = copyright.trimmingCharacters(in: .whitespacesAndNewlines)
        for (open, close) in [("(", ")"), ("（", "）")] where text.hasSuffix(close) {
            guard let start = text.range(of: open + "©", options: .backwards) else { continue }
            let description = text[..<start.lowerBound].trimmingCharacters(in: .whitespaces)
            let name = text[start.upperBound...].dropLast(close.count).trimmingCharacters(in: .whitespaces)
            return (description, name.isEmpty ? nil : "© " + name)
        }
        return (text, nil)
    }
}
