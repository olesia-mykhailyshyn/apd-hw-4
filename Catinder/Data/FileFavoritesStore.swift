import Foundation

final class FileFavoritesStore: FavoritesPersisting {
    static let fileName = "favorites.json"

    private let file: JSONFileStore<[Cat]>

    init(directory: URL) {
        file = JSONFileStore(url: directory.appending(path: Self.fileName))
    }

    func load() -> [Cat] { file.load() ?? [] }
    func save(_ cats: [Cat]) { file.save(cats) }
    func clear() { file.clear() }
}
