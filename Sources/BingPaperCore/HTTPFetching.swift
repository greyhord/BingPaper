import Foundation

/// Downloads the body at a URL. Lets tests run without the network.
public protocol HTTPFetching: Sendable {
    func data(from url: URL) async throws -> Data
}

public enum FetchError: LocalizedError, Equatable {
    case badStatus(Int)

    public var errorDescription: String? {
        switch self {
        case .badStatus(let code): "Bing answered with HTTP \(code)."
        }
    }
}

/// The real fetcher. Fails on anything but a 2xx answer.
public struct URLSessionFetcher: HTTPFetching {
    public init() {}

    public func data(from url: URL) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw FetchError.badStatus(http.statusCode)
        }
        return data
    }
}
