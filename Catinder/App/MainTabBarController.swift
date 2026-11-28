import SwiftUI
import UIKit

final class MainTabBarController: UITabBarController {
    init(discovery: DiscoveryViewModel, favorites: FavoritesModel) {
        super.init(nibName: nil, bundle: nil)

        let discoveryController = UIHostingController(rootView: DiscoveryView(model: discovery))
        discoveryController.tabBarItem = UITabBarItem(
            title: "Discover",
            image: UIImage(systemName: "cat"),
            selectedImage: UIImage(systemName: "cat.fill")
        )
        discoveryController.tabBarItem.accessibilityIdentifier = AccessibilityID.navDiscovery

        let favoritesController = UIHostingController(rootView: FavoritesView(model: favorites))
        favoritesController.tabBarItem = UITabBarItem(
            title: "Favorites",
            image: UIImage(systemName: "heart"),
            selectedImage: UIImage(systemName: "heart.fill")
        )
        favoritesController.tabBarItem.accessibilityIdentifier = AccessibilityID.navFavorites

        viewControllers = [discoveryController, favoritesController]
        selectedIndex = 0
        tabBar.tintColor = .systemOrange
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}
