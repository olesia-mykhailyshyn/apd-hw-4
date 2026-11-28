import Foundation
import Testing
@testable import Catinder

@MainActor
struct DiscoveryViewModelTests {
    let service = ControllableCatService()
    let favorites = FavoritesModel(persistence: InMemoryFavoritesPersistence())
    let preference = InMemoryBreedPreference()

    func makeModel() -> DiscoveryViewModel {
        DiscoveryViewModel(service: service, favorites: favorites, preferences: preference)
    }

    func complete(_ model: DiscoveryViewModel, with cat: Cat?) async {
        await service.waitForPendingRequest()
        let task = model.inFlight
        if let cat { service.succeed(with: cat) } else { service.fail() }
        await task?.value
    }

    @Test("Start requests exactly one cat, even if the screen appears again")
    func startIsIdempotent() async {
        let model = makeModel()
        model.start()
        model.start()
        await service.waitForPendingRequest()
        #expect(service.requests.count == 1)
    }

    @Test("While a request is pending the state is loading and next, retry and favorite do nothing")
    func pendingRequestShowsLoading() async {
        let model = makeModel()
        model.start()
        await service.waitForPendingRequest()

        #expect(model.state == .loading)
        #expect(model.currentCat == nil)

        model.next()
        model.retry()
        model.favoriteCurrentCat()
        #expect(service.requests.count == 1)
        #expect(favorites.cats.isEmpty)

        await complete(model, with: Fixture.milo)
        #expect(model.state == .loaded(Fixture.milo))
        #expect(!model.isLoading)
    }

    @Test("Next while loading does not start a second request")
    func singleRequestInFlight() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)

        model.next()
        model.next()
        model.next()
        await service.waitForPendingRequest()

        #expect(service.requests.count == 2)
        #expect(service.pendingCount == 1)
    }

    @Test("Next replaces the displayed cat")
    func nextReplacesCat() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)

        model.next()
        await complete(model, with: Fixture.luna)

        #expect(model.state == .loaded(Fixture.luna))
    }

    @Test("Failure shows error, retry requests again from the same service")
    func failureThenRetry() async {
        let model = makeModel()
        model.start()
        await complete(model, with: nil)
        #expect(model.state == .failed)

        model.retry()
        await complete(model, with: Fixture.milo)

        #expect(model.state == .loaded(Fixture.milo))
        #expect(service.requests.count == 2)
    }

    @Test("Retry is unavailable when nothing failed, next is unavailable after a failure")
    func actionsMatchState() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)
        model.retry()
        #expect(service.requests.count == 1)

        model.next()
        await complete(model, with: nil)
        model.next()
        #expect(service.requests.count == 2)
    }

    @Test("Favorite saves the displayed cat once")
    func favoriteDisplayedCat() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)

        model.favoriteCurrentCat()
        model.favoriteCurrentCat()

        #expect(favorites.cats == [Fixture.milo])
        #expect(model.isCurrentCatFavorite)
    }

    @Test("Filter is passed to the selected request, next and retry")
    func filterUsedByAllRequests() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)

        model.select(.tabby)
        await complete(model, with: Fixture.milo)
        model.next()
        await complete(model, with: nil)
        model.retry()
        await complete(model, with: Fixture.leo)

        #expect(service.requests == [nil, "tabby", "tabby", "tabby"])
        #expect(preference.stored == .tabby)
    }

    @Test("Selecting the active filter again requests the next cat for it")
    func reselectRequestsNextCat() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)

        model.select(.all)
        await complete(model, with: Fixture.luna)

        #expect(service.requests == [nil, nil])
        #expect(model.state == .loaded(Fixture.luna))
    }

    @Test("Switching away and back during one pending request keeps its result")
    func switchBackDuringLoading() async {
        let model = makeModel()
        model.start()
        await service.waitForPendingRequest()

        model.select(.tabby)
        model.select(.all)
        await complete(model, with: Fixture.milo)

        #expect(service.requests == [nil])
        #expect(model.state == .loaded(Fixture.milo))
        #expect(model.filter == .all)
    }

    @Test("Favorite does nothing after a failure")
    func favoriteAfterFailure() async {
        let model = makeModel()
        model.start()
        await complete(model, with: nil)

        model.favoriteCurrentCat()

        #expect(favorites.cats.isEmpty)
    }

    @Test("Selecting a filter while loading updates the selection at once and requests it after the pending request")
    func selectWhileLoadingIsQueued() async {
        let model = makeModel()
        model.start()
        await service.waitForPendingRequest()

        model.select(.tabby)
        #expect(model.filter == .tabby)
        #expect(preference.stored == .tabby)
        #expect(service.requests.count == 1)

        await complete(model, with: Fixture.luna)
        #expect(model.state == .loading)
        await complete(model, with: Fixture.milo)

        #expect(model.state == .loaded(Fixture.milo))
        #expect(service.requests == [nil, "tabby"])
    }

    @Test("Several filter taps during one pending request lead to one request for the last filter")
    func lastFilterWins() async {
        let model = makeModel()
        model.start()
        await service.waitForPendingRequest()

        model.select(.tabby)
        model.select(.siamese)
        await complete(model, with: Fixture.milo)
        await complete(model, with: Fixture.luna)

        #expect(service.requests == [nil, "siamese"])
        #expect(model.state == .loaded(Fixture.luna))
    }

    @Test("Stored filter drives the first request")
    func storedFilterOnLaunch() async {
        preference.stored = .siamese
        let model = makeModel()
        model.start()
        await service.waitForPendingRequest()
        #expect(service.requests == ["siamese"])
    }

    @Test("Switching filters keeps favorites")
    func filterKeepsFavorites() async {
        let model = makeModel()
        model.start()
        await complete(model, with: Fixture.milo)
        model.favoriteCurrentCat()

        model.select(.siamese)
        await complete(model, with: Fixture.luna)
        model.favoriteCurrentCat()

        #expect(favorites.cats.map(\.id) == ["milo", "luna"])
    }

    @Test("With the real fixture, next cycles milo, luna, leo, milo", .timeLimit(.minutes(1)))
    func realFixtureSequence() async {
        let model = DiscoveryViewModel(service: FixtureCatService(), favorites: favorites, preferences: preference)
        var seen: [String] = []
        model.start()
        for _ in 0..<4 {
            await model.inFlight?.value
            seen.append(model.currentCat?.id ?? "-")
            model.next()
        }
        #expect(seen == ["milo", "luna", "leo", "milo"])
    }
}
