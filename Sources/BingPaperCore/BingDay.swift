import Foundation

/// A calendar day as Bing names it, free of time zones.
public struct BingDay: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init?(year: Int, month: Int, day: Int) {
        let components = DateComponents(calendar: Self.calendar, year: year, month: month, day: day)
        guard (1...12).contains(month), (1...31).contains(day), components.isValidDate else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Parses Bing's `startdate`, e.g. `20261210`.
    public init?(bingStartDate text: String) {
        guard text.count == 8, text.allSatisfy(\.isASCIIDigit) else { return nil }
        let digits = Array(text)
        self.init(
            year: Int(String(digits[0..<4]))!,
            month: Int(String(digits[4..<6]))!,
            day: Int(String(digits[6..<8]))!
        )
    }

    /// Parses `yyyy-MM-dd`, e.g. `2026-12-10`.
    public init?(isoString text: String) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isASCIIDigit) })
        else { return nil }
        self.init(year: Int(parts[0])!, month: Int(parts[1])!, day: Int(parts[2])!)
    }

    public var isoString: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public var description: String { isoString }

    public static func < (lhs: BingDay, rhs: BingDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let day = BingDay(isoString: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a yyyy-MM-dd date: \(text)")
        }
        self = day
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(isoString)
    }

    private static let calendar = Calendar(identifier: .gregorian)
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
