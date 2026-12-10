import Foundation

/// The stored days, for stepping back and forth between them.
public struct WallpaperHistory: Sendable, Equatable {
    /// Unique days, oldest first.
    public let days: [BingDay]

    public init(days: [BingDay]) {
        self.days = Array(Set(days)).sorted()
    }

    public var latest: BingDay? { days.last }

    public func contains(_ day: BingDay) -> Bool {
        days.contains(day)
    }

    /// The nearest stored day before `day`.
    public func previous(before day: BingDay) -> BingDay? {
        days.last { $0 < day }
    }

    /// The nearest stored day after `day`.
    public func next(after day: BingDay) -> BingDay? {
        days.first { $0 > day }
    }
}
