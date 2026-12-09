// AvatarView.swift
// A colored circle with the user's initials.

import SwiftUI

struct AvatarView: View {
    let user: User
    let size: CGFloat

    var body: some View {
        Text(user.initials)
            .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.avatarColor(for: user.id).gradient, in: Circle())
            .accessibilityHidden(true)   // The name is already read out next to it.
    }
}
