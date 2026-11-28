import Foundation
import Observation

@Observable
final class DiscoveryViewModel {
    private(set) var state: DiscoveryState = .loading
    private(set) var filter: BreedFilter

    // the task lives here, not in the view, so switching tabs cannot cancel it
    @ObservationIgnored private(set) var inFlight: Task<Void, Never>?
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private let service: CatService
    @ObservationIgnored private let favorites: FavoritesModel
    @ObservationIgnored private let preferences: BreedPreferenceStoring

    init(service: CatService, favorites: FavoritesModel, preferences: BreedPreferenceStoring) {
        self.service = service
        self.favorites = favorites
        self.preferences = preferences
        filter = preferences.load()
    }

    var isLoading: Bool { inFlight != nil }

    var currentCat: Cat? {
        if case .loaded(let cat) = state { cat } else { nil }
    }

    var isCurrentCatFavorite: Bool {
        currentCat.map { favorites.contains($0.id) } ?? false
    }

    // runs once per launch, even if the screen appears again
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        request()
    }

    func next() {
        guard hasStarted, !isLoading, currentCat != nil else { return }
        request()
    }

    func retry() {
        guard hasStarted, !isLoading, state == .failed else { return }
        request()
    }

    func favoriteCurrentCat() {
        guard let cat = currentCat else { return }
        favorites.add(cat)
    }

    // every tap requests a cat; while loading, the pending request is reused or replaced when it ends
    func select(_ newFilter: BreedFilter) {
        if newFilter != filter {
            filter = newFilter
            preferences.save(newFilter)
        }
        guard hasStarted, !isLoading else { return }
        request()
    }

    private func request() {
        state = .loading
        let requestedFilter = filter
        inFlight = Task {
            let result: DiscoveryState
            do {
                result = .loaded(try await service.nextCat(breedID: requestedFilter.breedID))
            } catch {
                result = .failed
            }
            inFlight = nil
            if filter != requestedFilter {
                // filter changed while loading: drop this result and load the new filter
                request()
            } else {
                state = result
            }
        }
    }
}
