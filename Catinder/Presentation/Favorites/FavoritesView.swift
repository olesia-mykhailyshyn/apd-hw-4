import SwiftUI

struct FavoritesView: View {
    let model: FavoritesModel

    var body: some View {
        NavigationStack {
            Group {
                if model.cats.isEmpty {
                    EmptyFavoritesView()
                } else {
                    List {
                        ForEach(model.cats) { cat in
                            FavoriteRow(cat: cat) { model.remove(id: cat.id) }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Favorites")
        }
        .tint(.orange)
    }
}

// name and remove button stay separate accessibility elements
private struct FavoriteRow: View {
    let cat: Cat
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: cat.imageName)
                .font(.title2)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(cat.displayName)
                    .font(.headline)
                    .accessibilityIdentifier(AccessibilityID.favorite(cat.id))
                    .accessibilityValue(cat.id)
                Text(cat.breedName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(role: .destructive, action: onRemove) {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Remove \(cat.displayName) from favorites")
            .accessibilityIdentifier(AccessibilityID.removeFavorite(cat.id))
        }
        .padding(.vertical, 4)
    }
}

private struct EmptyFavoritesView: View {
    @ScaledMetric(relativeTo: .largeTitle) private var iconSize = 48

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart")
                .font(.system(size: iconSize))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("No favorites yet")
                .font(.title2.bold())
                .accessibilityIdentifier(AccessibilityID.favoritesEmpty)
            Text("Tap ♡ on a cat to save it.")
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}
