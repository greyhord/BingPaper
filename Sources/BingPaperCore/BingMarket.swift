import Foundation

/// A Bing region ("market"). Each one may get its own image of the day.
public struct BingMarket: Hashable, Sendable, Identifiable {
    public let code: String
    public let name: String

    public init(code: String, name: String) {
        self.code = code
        self.name = name
    }

    public var id: String { code }

    /// The `mkt` value sent to Bing; `nil` lets Bing pick the region by location.
    public var queryValue: String? { self == .automatic ? nil : code }

    public static let automatic = BingMarket(code: "auto", name: "Automatic (by location)")

    public static let all: [BingMarket] = [
        .automatic,
        BingMarket(code: "en-US", name: "United States"),
        BingMarket(code: "en-GB", name: "United Kingdom"),
        BingMarket(code: "en-CA", name: "Canada (English)"),
        BingMarket(code: "fr-CA", name: "Canada (French)"),
        BingMarket(code: "en-AU", name: "Australia"),
        BingMarket(code: "en-IN", name: "India"),
        BingMarket(code: "de-DE", name: "Germany"),
        BingMarket(code: "fr-FR", name: "France"),
        BingMarket(code: "es-ES", name: "Spain"),
        BingMarket(code: "it-IT", name: "Italy"),
        BingMarket(code: "pt-BR", name: "Brazil"),
        BingMarket(code: "ja-JP", name: "Japan"),
        BingMarket(code: "zh-CN", name: "China"),
    ]

    /// The market with this code, or `.automatic` when the code is unknown.
    public static func market(code: String) -> BingMarket {
        all.first { $0.code == code } ?? .automatic
    }
}
