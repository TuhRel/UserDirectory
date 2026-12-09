# User Directory

A SwiftUI app that loads users from the JSONPlaceholder REST API
(`https://jsonplaceholder.typicode.com/users`) and shows each user's name, email address and phone number.

## How it works

| Part | File |
|---|---|
| `User` model (`Codable`, with nested `Address`, `Geo`, `Company`) | `UserDirectory/Models/User.swift` |
| Download with `URLSession` + `async/await`, HTTP status check, `JSONDecoder` | `UserDirectory/Services/UserService.swift` |
| The valid URL and two broken ones for testing | `UserDirectory/Services/APIEndpoint.swift` |
| Screen state, loading, `do-catch` error handling, search and sort | `UserDirectory/ViewModels/UserListViewModel.swift` |
| Main screen: title, Load Users, list, loading indicator, refresh, errors | `UserDirectory/Views/UserListView.swift` |
| One row (name, email, phone) | `UserDirectory/Views/UserRowView.swift` |
| Details screen: contact, address and company | `UserDirectory/Views/UserDetailView.swift` |

## Creative features

- **Search by name** (search bar above the list)
- **User details screen** (tap a user), which also shows **address and company information**
- **Sort A–Z** (Options menu)

## Testing valid and invalid URLs

The **Options** menu has a *Testing: API URL* section:

- **Valid URL**: the real API. 10 users load.
- **Bad path (404)**: the server answers *404 Not Found*. The status-code check catches it and the app shows
  "The server returned an error (HTTP 404)".
- **Bad host (no server)**: the request can't connect. `do-catch` catches the `URLError` and the app shows
  "Couldn't reach the server".

The error screen has a **Try Again** button. Switch back to *Valid URL* and tap it to recover.

## Running

Open `UserDirectory.xcodeproj` in Xcode and run the **UserDirectory** scheme on an iPhone simulator (iOS 17+).
The app needs an internet connection.

Tests:

- `LogicTests/main.swift`: the model, decoding (with a saved copy of the real JSON), the status-code check,
  the error messages and the ViewModel. Instructions are at the top of the file.
- `UserDirectoryUITests`: taps through every feature in the simulator, including both invalid URLs.
