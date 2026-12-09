// UserListView.swift
// The main screen. Shows one of four states, depending on the ViewModel:
//   start screen (Load Users) -> loading -> the user list, or a friendly error message.

import SwiftUI

struct UserListView: View {
    @StateObject private var viewModel: UserListViewModel

    init(viewModel: UserListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("User Directory")
                .navigationDestination(for: User.self) { user in
                    UserDetailView(user: user)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { optionsMenu }
                    ToolbarItem(placement: .topBarTrailing) { refreshButton }
                }
        }
        .tint(Theme.accent)
    }

    // MARK: States

    @ViewBuilder
    private var content: some View {
        if let message = viewModel.errorMessage {
            ErrorStateView(message: message, endpoint: viewModel.endpoint) {
                load()
            }
        } else if viewModel.users.isEmpty && viewModel.isLoading {
            ProgressView("Loading users…")
                .controlSize(.large)
                .accessibilityIdentifier("loadingIndicator")
        } else if !viewModel.hasLoaded {
            startScreen
        } else {
            userList
        }
    }

    private var startScreen: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.2.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(Theme.accent.gradient)
            Text("Get the list of users from the JSONPlaceholder web API.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button(action: load) {
                Label("Load Users", systemImage: "arrow.down.circle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("loadUsersButton")
            TestingNote(endpoint: viewModel.endpoint)
        }
        .padding(32)
        .frame(maxWidth: 480)
    }

    private var userList: some View {
        List {
            Section {
                ForEach(viewModel.displayedUsers) { user in
                    NavigationLink(value: user) {
                        UserRowView(user: user)
                    }
                    .accessibilityIdentifier("row-\(user.id)")
                }
            } header: {
                Text(countText)
                    .accessibilityIdentifier("userCount")
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $viewModel.searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search by name")
        .refreshable { await viewModel.loadUsers() }   // Pull down to reload, too.
        .overlay {
            if viewModel.displayedUsers.isEmpty && !viewModel.searchText.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .overlay(alignment: .top) {
            // While reloading, the old list stays on screen and can still be scrolled.
            // (At the top: on iOS 26 the search bar sits at the bottom of the screen.)
            if viewModel.isLoading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Refreshing…")
                        .font(.subheadline.weight(.medium))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
                .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
                .padding(.top, 8)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("loadingIndicator")
            }
        }
        .animation(.default, value: viewModel.isLoading)
    }

    private var countText: String {
        let shown = viewModel.displayedUsers.count
        let total = viewModel.users.count
        let noun = total == 1 ? "user" : "users"
        let order = viewModel.sortAlphabetically ? ", A–Z" : ""
        return shown == total ? "\(total) \(noun)\(order)" : "\(shown) of \(total) \(noun)\(order)"
    }

    // MARK: Toolbar

    private var refreshButton: some View {
        Button(action: load) {
            Label("Refresh", systemImage: "arrow.clockwise")
        }
        .disabled(viewModel.isLoading)
        .accessibilityIdentifier("refreshButton")
    }

    private var optionsMenu: some View {
        Menu {
            Toggle(isOn: $viewModel.sortAlphabetically) {
                Label("Sort A–Z", systemImage: "textformat")
            }
            Section("Testing: API URL") {
                Picker("API URL", selection: $viewModel.endpoint) {
                    ForEach(APIEndpoint.allCases) { endpoint in
                        Text(endpoint.name).tag(endpoint)
                    }
                }
            }
        } label: {
            Label("Options", systemImage: "slider.horizontal.3")
        }
        .accessibilityIdentifier("optionsMenu")
    }

    /// Starts loading without blocking the button tap: the work runs in a Task.
    private func load() {
        Task { await viewModel.loadUsers() }
    }
}

// MARK: Error state

private struct ErrorStateView: View {
    let message: String
    let endpoint: APIEndpoint
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't Load Users", systemImage: "wifi.exclamationmark")
        } description: {
            VStack(spacing: 12) {
                Text(message)
                    .accessibilityIdentifier("errorMessage")
                TestingNote(endpoint: endpoint)
            }
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("retryButton")
        }
    }
}

/// Reminds the tester when a broken test URL is selected in the Options menu.
private struct TestingNote: View {
    let endpoint: APIEndpoint

    var body: some View {
        if endpoint != .valid {
            Label("Testing with: \(endpoint.name). Change it in Options.",
                  systemImage: "testtube.2")
                .font(.footnote)
                .foregroundStyle(.orange)
                .accessibilityIdentifier("testingNote")
        }
    }
}

#Preview {
    UserListView(viewModel: UserListViewModel())
}
