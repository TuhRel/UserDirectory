// User.swift
// The data the app shows. The property names match the JSON keys from
// https://jsonplaceholder.typicode.com/users, so JSONDecoder can fill them in automatically.

import Foundation

struct User: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let username: String
    let email: String
    let address: Address
    let phone: String       // Free-form text in the API, e.g. "1-770-736-8031 x56442"
    let website: String
    let company: Company

    /// Up to two letters for the avatar, skipping titles like "Mrs.": "Leanne Graham" -> "LG".
    var initials: String {
        let words = name.split(separator: " ").filter { !$0.hasSuffix(".") }
        return String(words.prefix(2).compactMap { $0.first }).uppercased()
    }
}

struct Address: Codable, Hashable {
    let street: String
    let suite: String
    let city: String
    let zipcode: String
    let geo: Geo
}

/// Map coordinates. The API sends them as text ("-37.3159"), so they are Strings here too.
struct Geo: Codable, Hashable {
    let lat: String
    let lng: String
}

struct Company: Codable, Hashable {
    let name: String
    let catchPhrase: String
    let bs: String
}
