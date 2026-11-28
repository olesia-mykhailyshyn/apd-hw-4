import Foundation

enum BreedFilter: String, CaseIterable, Identifiable {
    case all
    case tabby
    case siamese

    var id: String { rawValue }

    var breedID: String? {
        self == .all ? nil : rawValue
    }

    var title: String {
        switch self {
        case .all: "All"
        case .tabby: "Tabby"
        case .siamese: "Siamese"
        }
    }
}
