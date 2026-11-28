import XCTest

enum Scenario: String {
    case success
    case loading
    case failFirst = "fail-first"
}

extension XCUIApplication {
    static func launchCatinder(_ scenario: Scenario?, reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        if let scenario { app.launchEnvironment["CATINDER_SCENARIO"] = scenario.rawValue }
        if reset { app.launchEnvironment["CATINDER_RESET"] = "1" }
        app.launch()
        return app
    }
}

func waitFor(_ predicate: String, _ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
    let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: predicate), object: element)
    return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
}

struct TabBar {
    let app: XCUIApplication
    var discovery: XCUIElement { app.buttons["nav.discovery"] }
    var favorites: XCUIElement { app.buttons["nav.favorites"] }
}

struct DiscoveryScreen {
    let app: XCUIApplication

    var loading: XCUIElement { app.activityIndicators["cat.loading"] }
    var image: XCUIElement { app.images["cat.image"] }
    var name: XCUIElement { app.staticTexts["cat.name"] }
    var error: XCUIElement { app.staticTexts["cat.error"] }
    var retry: XCUIElement { app.buttons["cat.retry"] }
    var next: XCUIElement { app.buttons["cat.next"] }
    var favorite: XCUIElement { app.buttons["cat.favorite"] }
    var selection: XCUIElement { app.staticTexts["breed.selection"] }
    func breed(_ filter: String) -> XCUIElement { app.buttons["breed.\(filter)"] }

    var shownCatID: String? { name.exists ? name.value as? String : nil }

    func waitForCat(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let found = waitFor("exists == true AND value == '\(id)'", name)
        XCTAssertTrue(found, "Expected cat \(id), shown: \(shownCatID ?? "none")", file: file, line: line)
    }

    func waitForSelection(_ value: String, file: StaticString = #filePath, line: UInt = #line) {
        let found = waitFor("exists == true AND value == '\(value)'", selection)
        XCTAssertTrue(found, "Expected filter \(value), shown: \(selection.value as? String ?? "none")", file: file, line: line)
    }
}

struct FavoritesScreen {
    let app: XCUIApplication

    var empty: XCUIElement { app.staticTexts["favorites.empty"] }
    func row(_ id: String) -> XCUIElement { app.staticTexts["favorite.\(id)"] }
    func remove(_ id: String) -> XCUIElement { app.buttons["favorite.remove.\(id)"] }

    var orderedIDs: [String] {
        let rows = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'favorite.'"))
        return rows.allElementsBoundByIndex
            .sorted { $0.frame.minY < $1.frame.minY }
            .compactMap { $0.value as? String }
    }
}
