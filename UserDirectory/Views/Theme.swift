// Theme.swift
// The app's colors and sizes, kept in one place.

import SwiftUI

enum Theme {
    static let accent = Color.indigo

    /// Each user gets an avatar color based on their id, so it stays the same on every screen.
    private static let avatarColors: [Color] = [.indigo, .teal, .orange, .pink, .blue,
                                                .green, .purple, .red, .cyan, .brown]

    static func avatarColor(for id: Int) -> Color {
        avatarColors[abs(id) % avatarColors.count]
    }

    static let rowAvatarSize: CGFloat = 44
    static let detailAvatarSize: CGFloat = 88
}
