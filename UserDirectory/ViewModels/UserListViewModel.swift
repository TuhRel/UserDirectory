// UserListViewModel.swift
// Holds the screen's state (users, loading, error, search, sort) and does the loading.
// The views only read this state and call loadUsers(); they never touch the network.

import Foundation
import Combine

@MainActor
final class UserListViewModel: ObservableObject {
    @Published private(set) var users: [User] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    /// False until the first successful load, so the start screen with "Load Users" shows.
    @Published private(set) var hasLoaded = false

    @Published var searchText = ""
    @Published var sortAlphabetically = false
    /// Which address to load from. Changed only from the "Testing" part of the Options menu.
    @Published var endpoint: APIEndpoint = .valid

    private let service: UserFetching
    /// Extra wait before each request, in seconds. 0 in normal use; the UI tests set it so
    /// the loading indicator stays on screen long enough to be seen and checked.
    private let simulatedDelay: Double

    init(service: UserFetching = UserService(), simulatedDelay: Double = 0) {
        self.service = service
        self.simulatedDelay = simulatedDelay
    }

    /// The users to show: filtered by the search text, then sorted if Sort A-Z is on.
    var displayedUsers: [User] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        var result = users
        if !query.isEmpty {
            result = result.filter { $0.name.localizedCaseInsensitiveContains(query) }
        }
        if sortAlphabetically {
            result.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
        return result
    }

    /// Loads (or reloads) the users. Used by Load Users, Refresh, pull-to-refresh and Try Again.
    func loadUsers() async {
        guard !isLoading else { return }   // Ignore extra taps while a request is running.
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            if simulatedDelay > 0 {
                try await Task.sleep(nanoseconds: UInt64(simulatedDelay * 1_000_000_000))
            }
            users = try await service.fetchUsers(from: endpoint.url)
            hasLoaded = true
        } catch is CancellationError {
            // The request was cancelled (for example, the screen closed): not an error.
        } catch let error as URLError where error.code == .cancelled {
            // Same, reported by URLSession.
        } catch {
            users = []
            errorMessage = Self.message(for: error)
        }
    }

    /// Turns any error into a short message a user can understand.
    static func message(for error: Error) -> String {
        switch error {
        case APIError.badStatus(let code):
            return "The server returned an error (HTTP \(code)). Please try again later."
        case APIError.decoding:
            return "The server sent data the app couldn't read. Please try again later."
        case APIError.invalidResponse:
            return "The server sent an unexpected response. Please try again."
        case is URLError:
            return "Couldn't reach the server. Check your internet connection and try again."
        default:
            return "Something went wrong. Please try again."
        }
    }
}
