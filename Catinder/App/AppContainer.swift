import Foundation

final class AppContainer {
    static let defaultStorageDirectory = URL.applicationSupportDirectory.appending(path: "Catinder")

    let favorites: FavoritesModel
    let discovery: DiscoveryViewModel

    init(
        configuration: LaunchConfiguration = LaunchConfiguration(),
        storageDirectory: URL = AppContainer.defaultStorageDirectory
    ) {
        let favoritesStore = FileFavoritesStore(directory: storageDirectory)
        let breedPreference = FileBreedPreference(directory: storageDirectory)

        if configuration.shouldReset {
            favoritesStore.clear()
            breedPreference.clear()
        }

        let service = FixtureCatService(failFirst: configuration.failFirst)
        favorites = FavoritesModel(persistence: favoritesStore)
        discovery = DiscoveryViewModel(
            service: service,
            favorites: favorites,
            preferences: breedPreference
        )
    }
}
