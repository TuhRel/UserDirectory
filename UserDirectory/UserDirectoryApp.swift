// UserDirectoryApp.swift
// The app's starting point.

import SwiftUI

@main
struct UserDirectoryApp: App {
    var body: some Scene {
        WindowGroup {
            // "networkDelay" is 0 unless the UI tests launch the app with "-networkDelay 2",
            // which keeps the loading indicator visible long enough to check it.
            UserListView(viewModel: UserListViewModel(
                simulatedDelay: UserDefaults.standard.double(forKey: "networkDelay")))
        }
    }
}
