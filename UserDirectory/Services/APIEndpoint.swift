// APIEndpoint.swift
// The web addresses the app can load users from. Only `valid` is the real one: the other two
// are deliberately broken so the error handling can be tested from the app's Options menu.

import Foundation

enum APIEndpoint: String, CaseIterable, Identifiable {
    case valid
    case badPath
    case badHost

    var id: String { rawValue }

    /// The name shown in the Options menu.
    var name: String {
        switch self {
        case .valid: return "Valid URL"
        case .badPath: return "Bad path (404)"
        case .badHost: return "Bad host (no server)"
        }
    }

    var url: URL {
        switch self {
        case .valid:
            return URL(string: "https://jsonplaceholder.typicode.com/users")!
        case .badPath:
            // The server exists but this page doesn't, so it answers 404 Not Found.
            return URL(string: "https://jsonplaceholder.typicode.com/userz")!
        case .badHost:
            // ".invalid" names are reserved and never exist, so the request can't connect.
            return URL(string: "https://jsonplaceholder.invalid/users")!
        }
    }
}
