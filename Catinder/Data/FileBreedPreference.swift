import Foundation

final class FileBreedPreference: BreedPreferenceStoring {
    static let fileName = "breed-filter.json"

    private let file: JSONFileStore<String>

    init(directory: URL) {
        file = JSONFileStore(url: directory.appending(path: Self.fileName))
    }

    func load() -> BreedFilter { file.load().flatMap(BreedFilter.init(rawValue:)) ?? .all }
    func save(_ filter: BreedFilter) { file.save(filter.rawValue) }
    func clear() { file.clear() }
}
