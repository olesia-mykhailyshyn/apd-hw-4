import XCTest

final class CatinderFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: - loading and recovery

    func testLoadingHidesCatBlocksActionsAndKeepsNavigation() {
        let app = XCUIApplication.launchCatinder(.loading, reset: true)
        let discovery = DiscoveryScreen(app: app)
        let tabs = TabBar(app: app)

        XCTAssertTrue(discovery.loading.waitForExistence(timeout: 5))
        XCTAssertFalse(discovery.name.exists)
        XCTAssertFalse(discovery.image.exists)
        XCTAssertFalse(discovery.next.isHittable)
        XCTAssertFalse(discovery.favorite.isHittable)

        XCTAssertTrue(tabs.favorites.isHittable)
        tabs.favorites.tap()
        XCTAssertTrue(FavoritesScreen(app: app).empty.waitForExistence(timeout: 5))
        tabs.discovery.tap()
        XCTAssertTrue(discovery.loading.waitForExistence(timeout: 5))
    }

    func testFirstCatIsMiloWithImageAndDiscoverySelected() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        let tabs = TabBar(app: app)

        XCTAssertTrue(tabs.discovery.isSelected)
        discovery.waitForCat("milo")
        XCTAssertTrue(discovery.image.exists)
        XCTAssertFalse(discovery.loading.exists)
        XCTAssertTrue(discovery.next.isHittable)
        XCTAssertTrue(discovery.favorite.isHittable)
        XCTAssertTrue(tabs.discovery.isHittable)
        XCTAssertTrue(tabs.favorites.isHittable)
    }

    func testFailFirstShowsErrorAndRetryReturnsMilo() {
        let app = XCUIApplication.launchCatinder(.failFirst, reset: true)
        let discovery = DiscoveryScreen(app: app)

        XCTAssertTrue(discovery.error.waitForExistence(timeout: 10))
        XCTAssertTrue(discovery.retry.isHittable)
        XCTAssertFalse(discovery.name.exists)
        XCTAssertFalse(discovery.next.isHittable)
        XCTAssertFalse(discovery.favorite.isHittable)

        discovery.retry.tap()
        discovery.waitForCat("milo")
        XCTAssertFalse(discovery.error.exists)
    }

    func testLaunchWithoutScenarioWorksOffline() {
        let app = XCUIApplication.launchCatinder(nil, reset: true)
        let discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")
        XCTAssertTrue(discovery.image.exists)
    }

    // MARK: - next cat

    func testNextCyclesLunaLeoMilo() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")

        for id in ["luna", "leo", "milo"] {
            discovery.next.tap()
            discovery.waitForCat(id)
        }
    }

    func testNextHidesPreviousCatImmediately() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")

        discovery.next.tap()

        XCTAssertTrue(discovery.loading.exists)
        XCTAssertFalse(discovery.name.exists)
        XCTAssertFalse(discovery.image.exists)
        discovery.waitForCat("luna")
    }

    // MARK: - favorites

    func testFavoritesAddIdempotentOrderRemoveAndNavigation() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        let favorites = FavoritesScreen(app: app)
        let tabs = TabBar(app: app)

        tabs.favorites.tap()
        XCTAssertTrue(favorites.empty.waitForExistence(timeout: 5))
        tabs.discovery.tap()

        discovery.waitForCat("milo")
        discovery.favorite.tap()
        discovery.favorite.tap()
        discovery.next.tap()
        discovery.waitForCat("luna")
        discovery.favorite.tap()

        tabs.favorites.tap()
        XCTAssertTrue(favorites.row("milo").waitForExistence(timeout: 5))
        XCTAssertEqual(favorites.orderedIDs, ["milo", "luna"])
        XCTAssertFalse(favorites.empty.exists)

        favorites.remove("milo").tap()
        XCTAssertTrue(waitFor("exists == false", favorites.row("milo"), timeout: 5))
        XCTAssertEqual(favorites.orderedIDs, ["luna"])

        tabs.discovery.tap()
        XCTAssertEqual(discovery.shownCatID, "luna")
        XCTAssertFalse(discovery.loading.exists)

        discovery.next.tap()
        discovery.waitForCat("leo")
        discovery.next.tap()
        discovery.waitForCat("milo")
        discovery.favorite.tap()

        tabs.favorites.tap()
        XCTAssertTrue(favorites.row("milo").waitForExistence(timeout: 5))
        XCTAssertEqual(favorites.orderedIDs, ["luna", "milo"])
    }

    // MARK: - persistence

    func testFavoritesSurviveRelaunchAndRemovalsStick() {
        var app = XCUIApplication.launchCatinder(.success, reset: true)
        var discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")
        discovery.favorite.tap()
        discovery.next.tap()
        discovery.waitForCat("luna")
        discovery.favorite.tap()
        app.terminate()

        app = XCUIApplication.launchCatinder(.success, reset: false)
        var favorites = FavoritesScreen(app: app)
        TabBar(app: app).favorites.tap()
        XCTAssertTrue(favorites.row("milo").waitForExistence(timeout: 5))
        XCTAssertEqual(favorites.orderedIDs, ["milo", "luna"])
        favorites.remove("milo").tap()
        app.terminate()

        app = XCUIApplication.launchCatinder(.success, reset: false)
        favorites = FavoritesScreen(app: app)
        discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")
        TabBar(app: app).favorites.tap()
        XCTAssertTrue(favorites.row("luna").waitForExistence(timeout: 5))
        XCTAssertFalse(favorites.row("milo").exists)
        XCTAssertEqual(favorites.orderedIDs, ["luna"])
    }

    // MARK: - bonus: breed filter

    func testFilterControlsSetSelectionValue() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        discovery.waitForSelection("all")
        discovery.waitForCat("milo")

        discovery.breed("tabby").tap()
        discovery.waitForSelection("tabby")
        discovery.waitForCat("milo")

        discovery.breed("siamese").tap()
        discovery.waitForSelection("siamese")
        discovery.waitForCat("luna")

        discovery.breed("all").tap()
        discovery.waitForSelection("all")
        discovery.waitForCat("luna")
    }

    func testFilterTapDuringLoadingUpdatesSelection() {
        let app = XCUIApplication.launchCatinder(.loading, reset: true)
        let discovery = DiscoveryScreen(app: app)
        XCTAssertTrue(discovery.loading.waitForExistence(timeout: 5))

        XCTAssertTrue(discovery.breed("tabby").isHittable)
        discovery.breed("tabby").tap()
        discovery.waitForSelection("tabby")
        discovery.breed("siamese").tap()
        discovery.waitForSelection("siamese")

        XCTAssertTrue(discovery.loading.exists)
        XCTAssertFalse(discovery.name.exists)
    }

    func testFilteredNextSequences() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")

        discovery.breed("tabby").tap()
        discovery.waitForCat("milo")
        discovery.next.tap()
        discovery.waitForCat("leo")
        discovery.next.tap()
        discovery.waitForCat("milo")

        discovery.breed("siamese").tap()
        discovery.waitForCat("luna")
        discovery.next.tap()
        discovery.waitForCat("luna")
    }

    func testFilterSurvivesRelaunchAndResetRestoresAll() {
        var app = XCUIApplication.launchCatinder(.success, reset: true)
        var discovery = DiscoveryScreen(app: app)
        discovery.waitForCat("milo")
        discovery.breed("siamese").tap()
        discovery.waitForCat("luna")
        app.terminate()

        app = XCUIApplication.launchCatinder(.success, reset: false)
        discovery = DiscoveryScreen(app: app)
        discovery.waitForSelection("siamese")
        discovery.waitForCat("luna")
        app.terminate()

        app = XCUIApplication.launchCatinder(.success, reset: true)
        discovery = DiscoveryScreen(app: app)
        discovery.waitForSelection("all")
        discovery.waitForCat("milo")
    }

    func testFilterKeepsFavoritesAndFilteredCatCanBeSavedAndRemoved() {
        let app = XCUIApplication.launchCatinder(.success, reset: true)
        let discovery = DiscoveryScreen(app: app)
        let favorites = FavoritesScreen(app: app)
        let tabs = TabBar(app: app)

        discovery.waitForCat("milo")
        discovery.favorite.tap()
        discovery.breed("siamese").tap()
        discovery.waitForCat("luna")
        discovery.favorite.tap()
        discovery.breed("tabby").tap()
        discovery.waitForCat("milo")

        tabs.favorites.tap()
        XCTAssertTrue(favorites.row("luna").waitForExistence(timeout: 5))
        XCTAssertEqual(favorites.orderedIDs, ["milo", "luna"])

        favorites.remove("luna").tap()
        XCTAssertTrue(waitFor("exists == false", favorites.row("luna"), timeout: 5))
        XCTAssertEqual(favorites.orderedIDs, ["milo"])
    }
}
