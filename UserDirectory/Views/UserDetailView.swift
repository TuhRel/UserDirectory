// UserDetailView.swift
// The details screen (creative feature): contact, address and company information.

import SwiftUI

struct UserDetailView: View {
    let user: User

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    AvatarView(user: user, size: Theme.detailAvatarSize)
                    Text(user.name)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("detailName")
                    Text("@\(user.username)")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            Section("Contact") {
                DetailRow(title: "Email", value: user.email, icon: "envelope")
                DetailRow(title: "Phone", value: user.phone, icon: "phone")
                DetailRow(title: "Website", value: user.website, icon: "globe")
            }

            Section("Address") {
                DetailRow(title: "Street",
                          value: "\(user.address.street), \(user.address.suite)", icon: "house")
                DetailRow(title: "City", value: user.address.city, icon: "building.2")
                DetailRow(title: "ZIP code", value: user.address.zipcode, icon: "envelope.badge")
                DetailRow(title: "Coordinates",
                          value: "\(user.address.geo.lat), \(user.address.geo.lng)", icon: "mappin.and.ellipse")
            }

            Section("Company") {
                DetailRow(title: "Name", value: user.company.name, icon: "briefcase")
                DetailRow(title: "Catchphrase", value: user.company.catchPhrase, icon: "quote.bubble")
                DetailRow(title: "Business", value: user.company.bs, icon: "chart.line.uptrend.xyaxis")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(user.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// An icon, a small heading and its value.
private struct DetailRow: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Theme.accent)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .textSelection(.enabled)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
