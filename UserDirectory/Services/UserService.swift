// UserService.swift
// Downloads the user list with URLSession and async/await, checks the HTTP status code,
// and decodes the JSON into [User] with JSONDecoder.

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking   // Only needed on Linux/Windows, where URLSession lives here.
#endif

/// What can go wrong after the server answers.
enum APIError: Error, Equatable {
    case invalidResponse          // The answer wasn't an HTTP response at all
    case badStatus(Int)           // The server answered, but not with 200-299
    case decoding                 // The JSON didn't match the User model
}

/// Anything that can load users. The ViewModel depends on this instead of on UserService,
/// so the tests can swap in a fake that returns ready-made answers without the network.
protocol UserFetching {
    func fetchUsers(from url: URL) async throws -> [User]
}

struct UserService: UserFetching {
    var session: URLSession = UserService.makeSession()

    /// A session that gives up after 20 seconds without an answer (the default is 60), so a
    /// stuck connection turns into the friendly error message sooner.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        return URLSession(configuration: configuration)
    }

    func fetchUsers(from url: URL) async throws -> [User] {
        // `await` suspends this function until the download finishes. The main thread
        // stays free, so the app keeps responding to taps and scrolling meanwhile.
        let (data, response) = try await session.data(from: url)
        return try Self.decodeUsers(data: data, response: response)
    }

    /// Checks the status code, then turns the JSON into [User]. Kept separate from the
    /// download so it can be tested with saved JSON and made-up responses.
    static func decodeUsers(data: Data, response: URLResponse) throws -> [User] {
        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw APIError.badStatus(http.statusCode)
        }
        do {
            return try JSONDecoder().decode([User].self, from: data)
        } catch {
            throw APIError.decoding
        }
    }
}
