// main.swift (LogicTests)
// Tests the model, the JSON decoding, the status-code check, the error messages and the
// ViewModel without any user interface. Uses a saved copy of the real API answer
// (users.json) and a fake service, so most tests don't need the network.
// Build and run on a Mac with:
//   swiftc UserDirectory/Models/*.swift UserDirectory/Services/*.swift \
//     UserDirectory/ViewModels/*.swift LogicTests/main.swift -o LogicTests.out
//   ./LogicTests.out LogicTests/users.json
// Set LIVE_API=1 to also test the real web address and both broken ones.

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

var passed = 0
var failed = 0

func check(_ condition: Bool, _ name: String, line: Int = #line) {
    if condition {
        passed += 1
    } else {
        failed += 1
        print("FAIL (line \(line)): \(name)")
    }
}

/// Runs `body` and returns the error it throws, or nil if it doesn't throw.
func thrownError(_ body: () throws -> Void) -> Error? {
    do { try body(); return nil } catch { return error }
}

func response(_ status: Int) -> HTTPURLResponse {
    HTTPURLResponse(url: APIEndpoint.valid.url, statusCode: status,
                    httpVersion: "HTTP/1.1", headerFields: nil)!
}

let fixturePath = CommandLine.arguments.dropFirst().first ?? "LogicTests/users.json"
guard let fixture = FileManager.default.contents(atPath: fixturePath) else {
    print("Can't read \(fixturePath)")
    exit(1)
}

// MARK: Decoding the real JSON (Codable + JSONDecoder)

let users = try UserService.decodeUsers(data: fixture, response: response(200))
check(users.count == 10, "the saved API answer has 10 users")
let leanne = users[0]
check(leanne.id == 1 && leanne.name == "Leanne Graham" && leanne.username == "Bret",
      "first user's id, name and username")
check(leanne.email == "Sincere@april.biz", "email")
check(leanne.phone == "1-770-736-8031 x56442", "phone is kept exactly as the API sends it")
check(leanne.website == "hildegard.org", "website")
check(leanne.address.street == "Kulas Light" && leanne.address.suite == "Apt. 556"
      && leanne.address.city == "Gwenborough" && leanne.address.zipcode == "92998-3874",
      "nested address")
check(leanne.address.geo.lat == "-37.3159" && leanne.address.geo.lng == "81.1496",
      "map coordinates are decoded as text")
check(leanne.company.name == "Romaguera-Crona"
      && leanne.company.catchPhrase == "Multi-layered client-server neural-net"
      && leanne.company.bs == "harness real-time e-markets", "nested company")
check(Set(users.map(\.id)).count == 10, "every user has its own id")

// Encoding and decoding again gives the same users (Codable works both ways).
let roundTrip = try JSONDecoder().decode([User].self, from: JSONEncoder().encode(users))
check(roundTrip == users, "encode then decode gives the same users")

// MARK: Initials for the avatar

check(leanne.initials == "LG", "initials of a two-word name")
check(users.first { $0.id == 6 }?.initials == "DS", "the title in 'Mrs. Dennis Schulist' is skipped")
check(users.first { $0.id == 8 }?.initials == "NR", "only the first two words are used")

// MARK: Status code check and bad JSON

for status in [200, 201, 299] {
    check(thrownError { _ = try UserService.decodeUsers(data: fixture, response: response(status)) } == nil,
          "status \(status) is accepted")
}
for status in [199, 300, 404, 500] {
    let error = thrownError { _ = try UserService.decodeUsers(data: fixture, response: response(status)) }
    check(error as? APIError == .badStatus(status), "status \(status) is rejected as badStatus")
}
let notHTTP = URLResponse(url: APIEndpoint.valid.url, mimeType: nil,
                          expectedContentLength: 0, textEncodingName: nil)
check(thrownError { _ = try UserService.decodeUsers(data: fixture, response: notHTTP) } as? APIError
      == .invalidResponse, "a response that isn't HTTP is rejected")
for (bad, what) in [("not json", "text"), ("{\"id\": 1}", "an object, not a list"),
                    ("[{\"id\": 1, \"name\": \"No email\"}]", "missing fields")] {
    let error = thrownError { _ = try UserService.decodeUsers(data: Data(bad.utf8), response: response(200)) }
    check(error as? APIError == .decoding, "bad JSON (\(what)) is reported as a decoding error")
}
check((try? UserService.decodeUsers(data: Data("[]".utf8), response: response(200)))?.isEmpty == true,
      "an empty list decodes to no users")

// MARK: Error messages

let msg = UserListViewModel.message
check(msg(APIError.badStatus(404)).contains("HTTP 404"), "404 message names the status")
check(msg(APIError.badStatus(500)).contains("HTTP 500"), "500 message names the status")
check(msg(URLError(.cannotFindHost)).hasPrefix("Couldn't reach the server"), "unknown host message")
check(msg(URLError(.notConnectedToInternet)).hasPrefix("Couldn't reach the server"), "offline message")
check(msg(APIError.decoding).contains("couldn't read"), "decoding message")
check(msg(APIError.invalidResponse).contains("unexpected response"), "invalid response message")
struct OtherError: Error {}
check(msg(OtherError()) == "Something went wrong. Please try again.", "any other error")

// MARK: The endpoints

check(APIEndpoint.valid.url.absoluteString == "https://jsonplaceholder.typicode.com/users",
      "the valid URL is the one in the assignment")
check(UserService().session.configuration.timeoutIntervalForRequest == 20,
      "requests give up after 20 seconds")
check(APIEndpoint.allCases.map(\.name) == ["Valid URL", "Bad path (404)", "Bad host (no server)"],
      "menu names")

// MARK: ViewModel (with a fake service)

/// Returns ready-made answers instead of using the network, and remembers what was asked.
final class FakeService: UserFetching {
    var result: Result<[User], Error>
    var requestedURLs: [URL] = []
    init(_ result: Result<[User], Error>) { self.result = result }
    func fetchUsers(from url: URL) async throws -> [User] {
        requestedURLs.append(url)
        return try result.get()
    }
}

@MainActor
func viewModelTests() async {
    // Start state
    let fake = FakeService(.success(users))
    let vm = UserListViewModel(service: fake)
    check(vm.users.isEmpty && !vm.isLoading && vm.errorMessage == nil && !vm.hasLoaded,
          "starts empty, not loading, no error, not loaded yet")

    // Successful load
    await vm.loadUsers()
    check(vm.users.count == 10 && vm.hasLoaded, "load fills the list")
    check(!vm.isLoading, "loading indicator is off after a load")
    check(vm.errorMessage == nil, "no error after a successful load")
    check(fake.requestedURLs == [APIEndpoint.valid.url], "loads from the valid URL by default")

    // Search by name (case-insensitive, spaces around the text ignored)
    check(vm.displayedUsers.map(\.id) == Array(1...10), "no search shows everyone in API order")
    vm.searchText = "clem"
    check(vm.displayedUsers.map(\.name) == ["Clementine Bauch", "Clementina DuBuque"],
          "search 'clem' finds both Clementines")
    vm.searchText = "  GRAHAM "
    check(vm.displayedUsers.map(\.id) == [1], "search ignores case and surrounding spaces")
    vm.searchText = "zzz"
    check(vm.displayedUsers.isEmpty, "search with no match shows nobody")
    vm.searchText = "Sincere@april.biz"
    check(vm.displayedUsers.isEmpty, "search looks at names only, not emails")
    vm.searchText = ""

    // Sort A-Z
    vm.sortAlphabetically = true
    let sorted = vm.displayedUsers.map(\.name)
    check(sorted.first == "Chelsey Dietrich" && sorted.last == "Patricia Lebsack", "sorted A-Z")
    check(sorted == sorted.sorted { $0.lowercased() < $1.lowercased() }, "every name in order")
    vm.searchText = "clem"
    check(vm.displayedUsers.map(\.name) == ["Clementina DuBuque", "Clementine Bauch"],
          "search and sort work together")
    vm.searchText = ""
    vm.sortAlphabetically = false
    check(vm.displayedUsers.map(\.id) == Array(1...10), "turning sort off restores API order")
    check(vm.users.map(\.id) == Array(1...10), "sorting never changes the loaded list itself")

    // A failed refresh (404) clears the list and shows a friendly message
    fake.result = .failure(APIError.badStatus(404))
    vm.endpoint = .badPath
    await vm.loadUsers()
    check(fake.requestedURLs.last == APIEndpoint.badPath.url, "uses the endpoint chosen in the menu")
    check(vm.users.isEmpty, "the list is cleared when loading fails")
    check(vm.errorMessage?.contains("HTTP 404") == true, "404 shows the server-error message")
    check(!vm.isLoading, "loading indicator is off after an error")

    // No connection
    fake.result = .failure(URLError(.cannotFindHost))
    vm.endpoint = .badHost
    await vm.loadUsers()
    check(vm.errorMessage?.hasPrefix("Couldn't reach the server") == true, "bad host shows the connection message")

    // Try again with the valid URL: recovers and clears the error
    fake.result = .success(users)
    vm.endpoint = .valid
    await vm.loadUsers()
    check(vm.errorMessage == nil && vm.users.count == 10, "Try Again with the valid URL recovers")

    // A cancelled request is not shown as an error and keeps the list
    fake.result = .failure(URLError(.cancelled))
    await vm.loadUsers()
    check(vm.errorMessage == nil && vm.users.count == 10, "a cancelled request is ignored")
    fake.result = .failure(CancellationError())
    await vm.loadUsers()
    check(vm.errorMessage == nil && vm.users.count == 10, "a cancelled task is ignored")

    // Loading is on while the request runs, and a second tap meanwhile is ignored
    let slowFake = FakeService(.success(users))
    let slow = UserListViewModel(service: slowFake, simulatedDelay: 2)
    let first = Task { await slow.loadUsers() }
    try? await Task.sleep(nanoseconds: 100_000_000)
    check(slow.isLoading, "isLoading is true while the request is running")
    await slow.loadUsers()   // tapped again while still loading
    await first.value
    check(!slow.isLoading && slow.users.count == 10, "the slow load finishes")
    check(slowFake.requestedURLs.count == 1, "a second tap while loading doesn't send another request")

    // The main thread isn't blocked while waiting: other main-actor work runs meanwhile
    let waiting = UserListViewModel(service: FakeService(.success(users)), simulatedDelay: 2)
    var ticks = 0
    let load = Task { await waiting.loadUsers() }
    for _ in 0..<5 {
        try? await Task.sleep(nanoseconds: 20_000_000)
        ticks += 1
    }
    check(ticks == 5 && waiting.isLoading, "the main actor keeps running while a load waits")
    await load.value
}
await viewModelTests()

// MARK: Live requests (only with LIVE_API=1)

if ProcessInfo.processInfo.environment["LIVE_API"] == "1" {
    let service = UserService()
    do {
        let live = try await service.fetchUsers(from: APIEndpoint.valid.url)
        check(live.count == 10 && live[0].name == "Leanne Graham", "LIVE: the real URL returns 10 users")
    } catch {
        check(false, "LIVE: the real URL failed with \(error)")
    }
    do {
        _ = try await service.fetchUsers(from: APIEndpoint.badPath.url)
        check(false, "LIVE: the bad path should fail")
    } catch {
        check(error as? APIError == .badStatus(404), "LIVE: the bad path fails with 404 (got \(error))")
    }
    do {
        _ = try await service.fetchUsers(from: APIEndpoint.badHost.url)
        check(false, "LIVE: the bad host should fail")
    } catch {
        check(error is URLError, "LIVE: the bad host fails with a URLError (got \(error))")
        check(UserListViewModel.message(for: error).hasPrefix("Couldn't reach the server"),
              "LIVE: the bad host shows the connection message")
    }
}

print("\(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
