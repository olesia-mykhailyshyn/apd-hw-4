import Foundation
import Testing
@testable import Catinder

@MainActor
struct LaunchConfigurationTests {
    @Test(
        "Scenario variable selects the service mode; only fail-first fails first",
        arguments: [
            (["CATINDER_SCENARIO": "success"], LaunchConfiguration.Scenario.success, false),
            (["CATINDER_SCENARIO": "loading"], .loading, false),
            (["CATINDER_SCENARIO": "fail-first"], .failFirst, true),
            ([:], .none, false),
            (["CATINDER_SCENARIO": "something-else"], .none, false),
        ]
    )
    func scenarioMapping(environment: [String: String], scenario: LaunchConfiguration.Scenario, failFirst: Bool) {
        let configuration = LaunchConfiguration(environment: environment)
        #expect(configuration.scenario == scenario)
        #expect(configuration.failFirst == failFirst)
    }

    @Test("Only CATINDER_RESET=1 requests a reset")
    func resetFlag() {
        #expect(LaunchConfiguration(environment: ["CATINDER_RESET": "1"]).shouldReset)
        #expect(!LaunchConfiguration(environment: [:]).shouldReset)
        #expect(!LaunchConfiguration(environment: ["CATINDER_RESET": "0"]).shouldReset)
    }
}

@MainActor
struct AppContainerResetTests {
    @Test("Reset launch starts with no favorites and the `all` filter")
    func resetClearsPersistedData() {
        let storage = TemporaryDirectory()
        FileFavoritesStore(directory: storage.url).save([Fixture.milo])
        FileBreedPreference(directory: storage.url).save(.tabby)

        let container = AppContainer(
            configuration: LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"]),
            storageDirectory: storage.url
        )

        #expect(container.favorites.cats.isEmpty)
        #expect(container.discovery.filter == .all)
    }

    @Test("Relaunch without reset keeps favorites and filter")
    func relaunchKeepsPersistedData() {
        let storage = TemporaryDirectory()
        FileFavoritesStore(directory: storage.url).save([Fixture.milo, Fixture.luna])
        FileBreedPreference(directory: storage.url).save(.siamese)

        let container = AppContainer(
            configuration: LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success"]),
            storageDirectory: storage.url
        )

        #expect(container.favorites.cats.map(\.id) == ["milo", "luna"])
        #expect(container.discovery.filter == .siamese)
    }
}
