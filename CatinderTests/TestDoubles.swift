import Foundation
@testable import Catinder

// suspends every request until the test decides the outcome
@MainActor
final class ControllableCatService: CatService {
    private(set) var requests: [String?] = []
    private var pending: [CheckedContinuation<Cat, Error>] = []

    func nextCat(breedID: String?) async throws -> Cat {
        requests.append(breedID)
        return try await withCheckedThrowingContinuation { pending.append($0) }
    }

    var pendingCount: Int { pending.count }

    func waitForPendingRequest() async {
        while pending.isEmpty { await Task.yield() }
    }

    func succeed(with cat: Cat) {
        pending.removeFirst().resume(returning: cat)
    }

    func fail() {
        pending.removeFirst().resume(throwing: FixtureFailure.unavailable)
    }
}

final class InMemoryFavoritesPersistence: FavoritesPersisting {
    var stored: [Cat]
    init(_ stored: [Cat] = []) { self.stored = stored }
    func load() -> [Cat] { stored }
    func save(_ cats: [Cat]) { stored = cats }
    func clear() { stored = [] }
}

final class InMemoryBreedPreference: BreedPreferenceStoring {
    var stored: BreedFilter
    init(_ stored: BreedFilter = .all) { self.stored = stored }
    func load() -> BreedFilter { stored }
    func save(_ filter: BreedFilter) { stored = filter }
    func clear() { stored = .all }
}

enum Fixture {
    static let milo = FixtureCatService.cats[0]
    static let luna = FixtureCatService.cats[1]
    static let leo = FixtureCatService.cats[2]
}

final class TemporaryDirectory {
    let url = FileManager.default.temporaryDirectory.appending(path: "catinder-tests-\(UUID().uuidString)")

    deinit { try? FileManager.default.removeItem(at: url) }
}
