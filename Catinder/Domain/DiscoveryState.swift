import Foundation

enum DiscoveryState: Equatable {
    case loading
    case loaded(Cat)
    case failed
}

extension Cat {
    var displayName: String { id.capitalized }
}
