# ADR-0007: Visual design following Apple's Human Interface Guidelines

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md Required behavior 5 ("Layout and visual styling are otherwise open"); student requirement: Apple design

## Context

Layout and styling are not graded, but the student wants the app to look and behave like a native Apple app. The design must not weaken the accessibility contract (ADR-0006): every graded identifier must stay a separate, hittable element.

## Decisions

### D1. System components, one warm accent color

System components everywhere: `UITabBarController` (Liquid Glass on iOS 26), `NavigationStack` with large titles, `List` with `.insetGrouped`, `ProgressView`, button styles `.bordered` / `.borderedProminent`. Error and empty states copy the layout of `ContentUnavailableView` (symbol, title, description) but are built from plain views, so their identifiers stay on single text elements (ADR-0006 D4). One app tint, `.orange`, applied with `.tint(.orange)` on the screens and `tabBar.tintColor`. No asset catalog is added. System colors (`Color(.systemBackground)`, `.secondary`) adapt to dark mode automatically.

Rejected: default system blue (generic, though valid); custom fonts, gradients or images (against "native look", and more code).

### D2. Discovery screen

```
Discover                      ← large navigation title
[ All ][ Tabby ][ Siamese ]   ← capsule buttons, selected one filled (ADR-0009)
Showing: All                  ← breed.selection
┌───────────────────────┐
│     cat SF Symbol     │     ← cat.image, large, tinted, on a rounded card
│     Milo              │     ← cat.name (.largeTitle), value = "milo"
│     Tabby             │     ← breed (.title3, .secondary)
└───────────────────────┘
[ Next ]   [ ♡ Favorite ]     ← .bordered / .borderedProminent, full-width row
```

- **Loading:** `ProgressView("Finding a cat…")` in place of the card (`cat.loading`).
- **Error:** `exclamationmark.triangle`, "Couldn't load a cat", a short description and a `Retry` button (`cat.error`, `cat.retry`).
- **Saved state:** `heart` → `heart.fill`, title "Saved" (ADR-0006 D3).
- **No state-change animation.** The first version faded between states. The AI critique (point 4) noted that during a fade the old `cat.name` can stay in the accessibility tree next to `cat.loading`. The animation was removed, and `testNextHidesPreviousCatImmediately` checks that name and image are gone right after tapping next.

### D3. Favorites screen

- Large title "Favorites", `List` `.insetGrouped`, insertion order.
- Row: small cat symbol, name (`favorite.<id>`), breed in secondary text, trailing red `trash` button (`favorite.remove.<id>`, `.borderless`, label "Remove Milo from favorites").
- Empty: `heart` symbol, "No favorites yet" (`favorites.empty`), "Tap ♡ on a cat to save it."
- **No swipe-to-delete.** It is a standard gesture, but not required. The explicit button already covers the requirement, and less code means less risk.

### D4. Accessibility and polish

- **Dynamic Type:** text uses text styles (`.largeTitle`, `.body`…). Symbol and image sizes use `@ScaledMetric` (the cat image is capped at 200 pt). The discovery screen scrolls when content is taller than the screen; the filter capsules and the Next/Favorite pair switch from a row to a column with `ViewThatFits` when they do not fit. Checked on the simulator at accessibility text size (`artifacts/05-discovery-large-text.png`) and with an accessibility-size `#Preview`. (AI critique point 11: the first version had fixed sizes and no scrolling while this ADR claimed otherwise.)
- **VoiceOver:** meaningful labels ("Tabby cat", "Next cat", "Add Milo to favorites"); the selected filter has the `.isSelected` trait. State changes are announced ("Finding a cat", "Milo, Tabby", "Couldn't load a cat") with `AccessibilityNotification.Announcement` (critique point 12). The name is read as "Milo, milo" because the spec requires the ID as the accessibility value; we keep that (critique point 12, refuted part).
- **Motion:** none between states (see D2).
- **Haptics:** `.sensoryFeedback(.success, trigger:)` when a cat is saved.
- **Tab icons:** `cat` / `cat.fill` for Discover, `heart` / `heart.fill` for Favorites.

## Consequences

**We get:** a native look in light and dark mode, readable at every text size, usable with VoiceOver, with almost no custom styling code.

**We pay:** a small custom capsule segment component for the bonus (ADR-0009 D1) instead of the system `Picker`.

## Where in code

- `Catinder/Presentation/Discovery/DiscoveryView.swift` (scroll, announcements, preview), `CatCardView.swift`, `BreedFilterBar.swift`
- `Catinder/Presentation/Favorites/FavoritesView.swift`
- `Catinder/App/MainTabBarController.swift` (tab icons, tint)
