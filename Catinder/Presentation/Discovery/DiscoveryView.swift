import SwiftUI

struct DiscoveryView: View {
    let model: DiscoveryViewModel
    @ScaledMetric(relativeTo: .largeTitle) private var stateIconSize = 48

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 24) {
                        BreedFilterBar(selection: model.filter) { model.select($0) }
                        content
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .padding()
                    .frame(minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .navigationTitle("Discover")
        }
        .tint(.orange)
        .onAppear { model.start() }
        .onChange(of: model.state) { _, state in announce(state) }
    }

    // no animation between states: the old cat must leave the screen at once
    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            ProgressView("Finding a cat…")
                .controlSize(.large)
                .accessibilityIdentifier(AccessibilityID.loading)
        case .loaded(let cat):
            loaded(cat)
        case .failed:
            failed
        }
    }

    private func loaded(_ cat: Cat) -> some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            CatCardView(cat: cat)
            Spacer(minLength: 0)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { actionButtons(for: cat) }
                VStack(spacing: 12) { actionButtons(for: cat) }
            }
            .controlSize(.large)
        }
    }

    @ViewBuilder
    private func actionButtons(for cat: Cat) -> some View {
        Button {
            model.next()
        } label: {
            Label("Next", systemImage: "arrow.right")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Next cat")
        .accessibilityIdentifier(AccessibilityID.next)

        // not a toggle: tapping a saved cat again changes nothing
        Button {
            model.favoriteCurrentCat()
        } label: {
            Label(
                model.isCurrentCatFavorite ? "Saved" : "Favorite",
                systemImage: model.isCurrentCatFavorite ? "heart.fill" : "heart"
            )
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityLabel(
            model.isCurrentCatFavorite
                ? "\(cat.displayName) is saved to favorites"
                : "Add \(cat.displayName) to favorites"
        )
        .accessibilityIdentifier(AccessibilityID.favorite)
        .sensoryFeedback(.success, trigger: model.isCurrentCatFavorite) { _, isSaved in isSaved }
    }

    private var failed: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: stateIconSize))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Couldn't load a cat")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .accessibilityIdentifier(AccessibilityID.error)
            Text("Something went wrong. Try again.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                model.retry()
            } label: {
                Label("Retry", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier(AccessibilityID.retry)
        }
    }

    private func announce(_ state: DiscoveryState) {
        let text: String
        switch state {
        case .loading: text = "Finding a cat"
        case .loaded(let cat): text = "\(cat.displayName), \(cat.breedName)"
        case .failed: text = "Couldn't load a cat"
        }
        AccessibilityNotification.Announcement(text).post()
    }
}

private final class PreviewFavorites: FavoritesPersisting {
    func load() -> [Cat] { [] }
    func save(_ cats: [Cat]) {}
    func clear() {}
}

private final class PreviewBreed: BreedPreferenceStoring {
    func load() -> BreedFilter { .all }
    func save(_ filter: BreedFilter) {}
    func clear() {}
}

#Preview("accessibility text size") {
    DiscoveryView(
        model: DiscoveryViewModel(
            service: FixtureCatService(),
            favorites: FavoritesModel(persistence: PreviewFavorites()),
            preferences: PreviewBreed()
        )
    )
    .environment(\.dynamicTypeSize, .accessibility3)
}
