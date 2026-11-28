import Foundation
import Testing
@testable import Catinder

@MainActor
struct FavoritesModelTests {
    @Test("Adding a saved cat again changes nothing")
    func idempotentAdd() {
        let model = FavoritesModel(persistence: InMemoryFavoritesPersistence())
        model.add(Fixture.milo)
        model.add(Fixture.luna)
        model.add(Fixture.milo)
        #expect(model.cats.map(\.id) == ["milo", "luna"])
    }

    @Test("Removing then saving again appends at the end")
    func removeThenAddAppends() {
        let model = FavoritesModel(persistence: InMemoryFavoritesPersistence())
        model.add(Fixture.milo)
        model.add(Fixture.luna)
        model.remove(id: "milo")
        model.add(Fixture.milo)
        #expect(model.cats.map(\.id) == ["luna", "milo"])
    }

    @Test("Removing deletes only that cat")
    func removeOnlyThatCat() {
        let model = FavoritesModel(persistence: InMemoryFavoritesPersistence())
        model.add(Fixture.milo)
        model.add(Fixture.luna)
        model.add(Fixture.leo)
        model.remove(id: "luna")
        #expect(model.cats.map(\.id) == ["milo", "leo"])
        #expect(!model.contains("luna"))
    }

    @Test("Every add and remove is written to storage")
    func changesArePersisted() {
        let persistence = InMemoryFavoritesPersistence()
        let model = FavoritesModel(persistence: persistence)
        model.add(Fixture.milo)
        #expect(persistence.stored == [Fixture.milo])
        model.add(Fixture.leo)
        model.remove(id: "milo")
        #expect(persistence.stored == [Fixture.leo])
    }
}

@MainActor
struct PersistenceTests {
    @Test("Favorites written by one launch are read back by the next, in order, with cat data")
    func favoritesSurviveRelaunch() {
        let storage = TemporaryDirectory()
        let firstLaunch = FavoritesModel(persistence: FileFavoritesStore(directory: storage.url))
        firstLaunch.add(Fixture.leo)
        firstLaunch.add(Fixture.luna)
        firstLaunch.remove(id: "leo")
        firstLaunch.add(Fixture.milo)

        let secondLaunch = FavoritesModel(persistence: FileFavoritesStore(directory: storage.url))

        #expect(secondLaunch.cats == [Fixture.luna, Fixture.milo])
    }

    @Test("Unreadable stored data loads as an empty list")
    func corruptDataFallsBack() throws {
        let storage = TemporaryDirectory()
        try FileManager.default.createDirectory(at: storage.url, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: storage.url.appending(path: FileFavoritesStore.fileName))
        #expect(FileFavoritesStore(directory: storage.url).load().isEmpty)
    }

    @Test("Filter round-trips; missing or unknown values mean all")
    func filterPersistence() {
        let storage = TemporaryDirectory()
        let store = FileBreedPreference(directory: storage.url)
        #expect(store.load() == .all)
        store.save(.tabby)
        #expect(FileBreedPreference(directory: storage.url).load() == .tabby)
        JSONFileStore<String>(url: storage.url.appending(path: FileBreedPreference.fileName)).save("persian")
        #expect(store.load() == .all)
        store.clear()
        #expect(store.load() == .all)
    }
}
