import Foundation

protocol FavoritesPersisting {
    func load() -> [Cat]
    func save(_ cats: [Cat])
    func clear()
}

protocol BreedPreferenceStoring {
    func load() -> BreedFilter
    func save(_ filter: BreedFilter)
    func clear()
}
