// UserRowView.swift
// One row in the list: avatar, name, email address and phone number.

import SwiftUI

struct UserRowView: View {
    let user: User

    var body: some View {
        HStack(spacing: 14) {
            AvatarView(user: user, size: Theme.rowAvatarSize)
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Group {
                    Label(user.email, systemImage: "envelope")
                    Label(user.phone, systemImage: "phone")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .labelStyle(RowLabelStyle())
            }
        }
        .padding(.vertical, 4)
    }
}

/// A small icon and text with a fixed-width icon column, so the text lines up.
private struct RowLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon
                .font(.caption)
                .frame(width: 16)
            configuration.title
                .lineLimit(1)
        }
    }
}
