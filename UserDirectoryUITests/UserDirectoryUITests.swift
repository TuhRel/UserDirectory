// UserDirectoryUITests.swift
// Taps through the app in an iPhone simulator, checks what is on screen, and takes the
// screenshots. These tests use the real JSONPlaceholder API, so they need the internet.

import XCTest

final class UserDirectoryUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        // Wait 6 seconds before each request so the loading indicator can be seen and checked
        // (taps on the cloud Mac can take a few seconds to finish).
        app.launchArguments = ["-networkDelay", "6"]
        app.launch()
    }

    // MARK: Main features

    /// The start screen has the title and the Load Users button.
    @MainActor
    func test1StartScreen() {
        XCTAssertTrue(app.buttons["loadUsersButton"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["loadUsersButton"].label, "Load Users")
        XCTAssertTrue(app.navigationBars["User Directory"].exists, "the app title is shown")
        XCTAssertFalse(element("testingNote").exists, "no testing note with the valid URL")
        takeScreenshot("01-start-screen")
    }

    /// Load Users shows the loading indicator, then all 10 users with name, email and phone.
    @MainActor
    func test2LoadUsers() {
        tapLoadUsers()
        XCTAssertTrue(element("loadingIndicator").waitForExistence(timeout: 5), "loading indicator shows")
        takeScreenshot("02-loading")

        waitForList()
        XCTAssertFalse(element("loadingIndicator").exists, "loading indicator goes away")
        waitForLabel("10 users", on: element("userCount"))
        let first = row(1).label
        for text in ["Leanne Graham", "Sincere@april.biz", "1-770-736-8031 x56442"] {
            XCTAssertTrue(first.contains(text), "first row shows \(text) (row label: \(first))")
        }
        takeScreenshot("03-user-list")
    }

    /// Search by name (creative feature).
    @MainActor
    func test3SearchByName() {
        tapLoadUsers()
        waitForList()
        let search = app.searchFields["Search by name"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("clem")
        waitForLabel("2 of 10 users", on: element("userCount"))
        XCTAssertTrue(row(3).exists && row(10).exists, "both Clementines are shown")
        XCTAssertFalse(row(1).exists, "other users are hidden")
        takeScreenshot("04-search")

        search.typeText("xyz")
        let noResults = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "No Results"))
        XCTAssertTrue(noResults.firstMatch.waitForExistence(timeout: 5), "no-match message")
    }

    /// Tapping a user opens the details screen with contact, address and company (creative feature).
    @MainActor
    func test4UserDetails() {
        tapLoadUsers()
        waitForList()
        row(1).tap()
        XCTAssertTrue(element("detailName").waitForExistence(timeout: 5))
        XCTAssertEqual(element("detailName").label, "Leanne Graham")
        for text in ["@Bret", "hildegard.org"] {
            XCTAssertTrue(anyLabel(contains: text), "details show \(text)")
        }
        takeScreenshot("05-user-details")
        // The address and company are further down the screen.
        for text in ["Gwenborough", "Romaguera-Crona"] {
            XCTAssertTrue(revealLabel(containing: text), "details show \(text)")
        }
        takeScreenshot("06-user-details-company")

        app.navigationBars.buttons.firstMatch.tap()   // Back
        XCTAssertTrue(row(1).waitForExistence(timeout: 5), "back to the list")
    }

    /// Sort A-Z from the Options menu (creative feature).
    @MainActor
    func test5SortAlphabetically() {
        tapLoadUsers()
        waitForList()
        chooseInOptionsMenu("Sort A–Z")
        waitForLabel("10 users, A–Z", on: element("userCount"))
        // Sorted: Chelsey Dietrich (5), Clementina DuBuque (10), Clementine Bauch (3), ...
        XCTAssertTrue(row(5).exists && row(10).exists && row(3).exists)
        XCTAssertLessThan(row(5).frame.minY, row(10).frame.minY, "Chelsey is first")
        XCTAssertLessThan(row(10).frame.minY, row(3).frame.minY, "Clementina before Clementine")
        takeScreenshot("07-sorted-a-z")
    }

    /// Refresh reloads the data: the loading indicator shows, and the list stays usable.
    @MainActor
    func test6Refresh() {
        // A longer wait here: tapping and scrolling on the cloud Mac take several seconds,
        // and the request must still be running when the scroll is checked.
        app.terminate()
        app.launchArguments = ["-networkDelay", "10"]
        app.launch()
        tapLoadUsers()
        waitForList()
        app.buttons["refreshButton"].tap()
        XCTAssertTrue(element("loadingIndicator").waitForExistence(timeout: 5), "refresh shows loading")
        XCTAssertFalse(app.buttons["refreshButton"].isEnabled, "refresh is off while loading")
        takeScreenshot("10-refreshing")
        // The app stays responsive: the list can still be scrolled while it reloads.
        XCTAssertTrue(row(1).exists)
        app.collectionViews.firstMatch.swipeUp()
        XCTAssertTrue(element("loadingIndicator").exists, "still loading after the scroll")
        waitUntilGone(element("loadingIndicator"), timeout: 15)
        XCTAssertTrue(app.buttons["refreshButton"].isEnabled)
        app.collectionViews.firstMatch.swipeDown()   // Back to the top, where the count is.
        waitForLabel("10 users", on: element("userCount"))
    }

    // MARK: Error handling: valid vs invalid URLs

    /// Bad path: the server answers 404, so the status-code check shows an error message.
    @MainActor
    func test7InvalidURLBadPath() {
        chooseInOptionsMenu("Bad path (404)")
        XCTAssertTrue(element("testingNote").waitForExistence(timeout: 3))
        tapLoadUsers()
        XCTAssertTrue(element("errorMessage").waitForExistence(timeout: 15))
        XCTAssertTrue(element("errorMessage").label.contains("HTTP 404"), element("errorMessage").label)
        XCTAssertTrue(app.buttons["retryButton"].exists)
        takeScreenshot("08-error-bad-path")

        // Back to the valid URL, then Try Again: the users load.
        chooseInOptionsMenu("Valid URL")
        app.buttons["retryButton"].tap()
        waitForList()
        XCTAssertFalse(element("errorMessage").exists)
    }

    /// Bad host: the request can't connect, so do-catch shows a connection message.
    @MainActor
    func test8InvalidURLBadHost() {
        chooseInOptionsMenu("Bad host (no server)")
        tapLoadUsers()
        XCTAssertTrue(element("errorMessage").waitForExistence(timeout: 30))
        XCTAssertTrue(element("errorMessage").label.hasPrefix("Couldn't reach the server"),
                      element("errorMessage").label)
        takeScreenshot("09-error-bad-host")
    }

    // MARK: Demo recording

    /// A slower walk through every feature, recorded as the demo video (about 2.5 minutes).
    /// Runs only when the workflow sets USERS_DEMO=1.
    @MainActor
    func testDemoWalkthrough() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["USERS_DEMO"] == "1",
                          "Only runs while recording the demo video")
        XCTAssertTrue(app.buttons["loadUsersButton"].waitForExistence(timeout: 10))
        caption("User Directory: a SwiftUI app that loads users from a REST API.")
        pause(8)

        caption("Load Users downloads the list with URLSession and async/await.")
        pause(4)
        tapLoadUsers()
        XCTAssertTrue(element("loadingIndicator").waitForExistence(timeout: 5))
        caption("A loading indicator shows while the request runs.")
        waitForList()
        pause(2)
        caption("JSONDecoder turns the JSON into User structs: name, email and phone.")
        pause(9)

        caption("The app stays responsive: the list scrolls while data loads.")
        app.buttons["refreshButton"].tap()
        pause(1)
        app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        pause(2)
        app.collectionViews.firstMatch.swipeDown(velocity: .slow)
        waitUntilGone(element("loadingIndicator"), timeout: 15)
        pause(4)

        caption("Search by name (creative feature).")
        let search = app.searchFields["Search by name"]
        search.tap()
        pause(1)
        for letter in ["c", "l", "e", "m"] {
            search.typeText(letter)
            pause(0.6)
        }
        waitForLabel("2 of 10 users", on: element("userCount"))
        pause(7)
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        waitForLabel("10 users", on: element("userCount"))
        pause(1)
        closeSearch()
        pause(2)

        caption("Sort A–Z from the Options menu (creative feature).")
        pause(2)
        chooseInOptionsMenu("Sort A–Z", slowly: true)
        waitForLabel("10 users, A–Z", on: element("userCount"))
        pause(7)

        caption("Tap a user for the details screen: contact, address and company (creative feature).")
        row(5).tap()
        XCTAssertTrue(element("detailName").waitForExistence(timeout: 5))
        pause(5)
        app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        pause(5)
        app.collectionViews.firstMatch.swipeDown(velocity: .slow)
        pause(2)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row(5).waitForExistence(timeout: 5))
        pause(2)

        caption("Testing an invalid URL: the bad path returns HTTP 404.")
        chooseInOptionsMenu("Bad path (404)", slowly: true)
        app.buttons["refreshButton"].tap()
        XCTAssertTrue(element("errorMessage").waitForExistence(timeout: 15))
        caption("The status code is checked, and a friendly message is shown.")
        pause(10)

        caption("Another invalid URL: a host that doesn't exist.")
        chooseInOptionsMenu("Bad host (no server)", slowly: true)
        app.buttons["retryButton"].tap()
        XCTAssertTrue(element("loadingIndicator").waitForExistence(timeout: 5))
        let unreachable = NSPredicate(format: "label BEGINSWITH %@", "Couldn't reach the server")
        wait(for: unreachable, on: element("errorMessage"), "connection message", timeout: 30)
        caption("do-catch catches the connection error and explains it.")
        pause(10)

        caption("Back to the valid URL. Try Again loads the users.")
        chooseInOptionsMenu("Valid URL", slowly: true)
        app.buttons["retryButton"].tap()
        waitForList()
        pause(4)
        caption("Pull down to refresh also reloads the list.")
        app.collectionViews.firstMatch.swipeDown(velocity: .slow)
        waitUntilGone(element("loadingIndicator"), timeout: 15)
        pause(7)
        caption("")
    }

    // MARK: Helpers

    @MainActor
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// The list row of the user with this id.
    @MainActor
    private func row(_ id: Int) -> XCUIElement {
        element("row-\(id)")
    }

    @MainActor
    private func anyLabel(contains text: String) -> Bool {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.exists
    }

    /// Scrolls down (up to 4 times) until some text containing `text` is on screen.
    @MainActor
    private func revealLabel(containing text: String) -> Bool {
        let item = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        for _ in 0..<4 {
            if item.exists && item.isHittable { return true }
            app.collectionViews.firstMatch.swipeUp(velocity: .slow)
        }
        return item.exists && item.isHittable
    }

    /// Closes the search bar. On iOS 26 the navigation bar (with the Options and Refresh
    /// buttons) is hidden while searching; its close button is labeled "close".
    @MainActor
    private func closeSearch() {
        for label in ["close", "Close", "Cancel"] where app.buttons[label].exists {
            app.buttons[label].tap()
            break
        }
        XCTAssertTrue(app.buttons["optionsMenu"].waitForExistence(timeout: 5), "search closed")
    }

    @MainActor
    private func tapLoadUsers() {
        let button = app.buttons["loadUsersButton"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
    }

    /// Waits for the downloaded list (the request goes over the internet). Looks for any
    /// user row, because when the list is sorted or scrolled, user 1 may be off screen.
    @MainActor
    private func waitForList(file: StaticString = #filePath, line: UInt = #line) {
        let anyRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "row-")).firstMatch
        XCTAssertTrue(anyRow.waitForExistence(timeout: 30), "the user list appears",
                      file: file, line: line)
    }

    /// Opens the Options menu and taps one of its items.
    @MainActor
    private func chooseInOptionsMenu(_ item: String, slowly: Bool = false) {
        let menu = app.buttons["optionsMenu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        if slowly { pause(2.5) }
        let button = app.buttons[item]
        let target = button.waitForExistence(timeout: 3) ? button : app.switches[item]
        XCTAssertTrue(target.exists, "\(item) is in the Options menu")
        target.tap()
        if slowly { pause(1.5) }
    }

    @MainActor
    private func waitForLabel(_ label: String, on item: XCUIElement,
                              file: StaticString = #filePath, line: UInt = #line) {
        wait(for: NSPredicate(format: "label == %@", label), on: item,
             "Expected the label \"\(label)\"", timeout: 10, file: file, line: line)
    }

    @MainActor
    private func waitUntilGone(_ item: XCUIElement, timeout: TimeInterval,
                               file: StaticString = #filePath, line: UInt = #line) {
        wait(for: NSPredicate(format: "exists == false"), on: item,
             "Expected the element to disappear", timeout: timeout, file: file, line: line)
    }

    @MainActor
    private func wait(for predicate: NSPredicate, on item: XCUIElement, _ message: String,
                      timeout: TimeInterval,
                      file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: item)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: timeout), .completed,
                       message, file: file, line: line)
    }

    /// Prints a caption with the time, so the demo video can be captioned afterwards.
    private func caption(_ text: String) {
        print("DEMO-CAPTION|\(Date().timeIntervalSince1970)|\(text)")
    }

    private func pause(_ seconds: Double) {
        Thread.sleep(forTimeInterval: seconds)
    }

    @MainActor
    private func takeScreenshot(_ name: String) {
        Thread.sleep(forTimeInterval: 1)   // Let animations finish first.
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
