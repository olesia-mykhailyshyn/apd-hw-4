import Foundation
import Observation

@Observable
final class FavoritesModel {
    private(set) var cats: [Cat]

    @ObservationIgnored private let persistence: FavoritesPersisting

    init(persistence: FavoritesPersisting) {
        self.persistence = persistence
        cats = persistence.load()
    }

    func contains(_ id: String) -> Bool {
        cats.contains { $0.id == id }
    }

    func add(_ cat: Cat) {
        guard !contains(cat.id) else { return }
        cats.append(cat)
        persistence.save(cats)
    }

    func remove(id: String) {
        guard contains(id) else { return }
        cats.removeAll { $0.id == id }
        persistence.save(cats)
    }
}
