# ADR-0006: Navigation and accessibility contract

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md Required behavior 1, 3 and 5; grading categories "Navigation and accessibility", "Loading and recovery", "Favorites"

## Context

The staff XCUITests locate everything by exact identifiers and some by accessibility value. They also check whether elements are *hittable*. Every category is all-or-nothing, so one unreachable identifier costs the whole category.

Relevant rules:

- `nav.favorites` opens favorites and `nav.discovery` returns without a new request. Navigation stays available while a request is pending. Discovery is initially selected.
- While loading, next and favorite are **not hittable**. Controls are hittable when their action is available.
- Saving an already saved cat is idempotent, and the grader taps `cat.favorite` again to check this.
- Each favorite has an element `favorite.<id>` (value = ID) and a button `favorite.remove.<id>`.

Known SwiftUI pitfalls: identifiers on `TabView` tab items and segmented `Picker` segments do not reliably reach XCUITest. A combined accessibility element hides its children. A *disabled* button is still reported as hittable when it is on screen (verified, see D2).

## Decisions

### D1. Tabs: `UITabBarController` with SwiftUI screens

Options: (A) SwiftUI `TabView`; (B) UIKit `UITabBarController`, each tab a `UIHostingController` with a SwiftUI screen.

**Chosen: B.**
- `tabBarItem.accessibilityIdentifier = "nav.discovery"` / `"nav.favorites"` is reliable.
- iOS itself exposes the selected tab through the `isSelected` trait, which matches "discovery is initially selected" (`selectedIndex = 0`).
- Both screens stay alive, so returning to discovery shows the same state and starts no request (ADR-0003 D4).
- The tab bar is fully system-styled (Liquid Glass on iOS 26).

This fits ADR-0001: SwiftUI screens hosted by UIKit containers.

### D2. Unavailable actions are not rendered

Disabling is not enough, because a disabled on-screen button is still hittable.

**Evidence (2026-11-28, AI critique point 3).** The critique noted that this premise had not been tested. Spike: during loading we temporarily rendered `cat.next` and `cat.favorite` with `.disabled(true)` and ran `testLoadingHidesCatBlocksActionsAndKeepsNavigation` on the iPhone 17 / iOS 26.5 simulator. `XCTAssertFalse(discovery.next.isHittable)` **failed**: XCUITest reports a disabled SwiftUI button as hittable. The spike was reverted. Removing unavailable buttons is therefore required, not a stylistic choice. A query for a non-existent element returns `isHittable == false` without failing.

The discovery screen renders per state:

| State | Visible elements |
|---|---|
| `.loading` | `cat.loading` (plus the bonus filter bar, always enabled, ADR-0009 D4) |
| `.loaded(cat)` | `cat.image`, `cat.name`, `cat.next`, `cat.favorite` |
| `.failed` | `cat.error`, `cat.retry` |

Hidden elements are absent from the hierarchy, which covers "hide `cat.image` and `cat.name`" and "next/favorite not hittable" together. Our own XCUITest checks this in the `loading` scenario (ADR-0008).

### D3. Favorite button is not a toggle

`cat.favorite` stays visible and enabled for an already saved cat. Its icon and title change from `heart` "Favorite" to `heart.fill` "Saved"; its VoiceOver label changes from "Add Milo to favorites" to "Milo is saved to favorites". Tapping again does nothing, per the idempotency rule. Removing happens only on the favorites screen.

### D4. Accessibility values and element structure

| Identifier | Element | Value |
|---|---|---|
| `cat.name` | `Text` with the cat ID | cat ID (`.accessibilityValue`) |
| `cat.image` | `Image(systemName: cat.imageName)` with a label like "Tabby cat" | — |
| `favorite.<id>` | the name `Text` inside the row | cat ID |
| `favorite.remove.<id>` | a separate `Button` beside it, `.borderless` style | — |
| `favorites.empty` | the "No favorites yet" `Text` inside a custom empty-state `VStack` | — |
| `cat.error` | the "Couldn't load a cat" `Text` inside a custom error `VStack` | — |
| `breed.selection` | visible "Showing: …" label (ADR-0009) | `all` / `tabby` / `siamese` |

Identifiers sit on plain `Text` views rather than on `ContentUnavailableView`, so each one is a single static text and is not merged into or copied onto container children. Element types follow the natural control: text → static text, spinner → activity indicator, image → image, buttons → buttons. We do not try to guess other query types the grader might use (AI critique point 10, refuted: the spec only says "an element", and adding duplicate identifiers would make queries ambiguous).

Rows are **not** combined with `.accessibilityElement(children: .combine)`, so the remove button stays a separate, findable element. The `.borderless` button style stops a tap anywhere in a `List` row from triggering remove.

### D5. Favorites list layout

A SwiftUI `List` in insertion order, earliest at the top. Identifiers are built from `cat.id`, so they stay stable when items are removed and added again.

## Consequences

**We get:** reliable identifiers on every grader-facing element; "not hittable" guaranteed by structure, not by an enabled flag; a native tab bar.

**We pay:** a small UIKit tab container next to SwiftUI screens; buttons appear and disappear between states instead of only greying out. This matches the state-driven design but is a deliberate UX trade-off, recorded here.

**Rejected:** SwiftUI `TabView` (identifier risk); disabling buttons in place (still hittable); a favorite toggle (breaks idempotent re-add).

## Where in code

- `Catinder/App/MainTabBarController.swift`
- `Catinder/Presentation/Discovery/DiscoveryView.swift`
- `Catinder/Presentation/Favorites/FavoritesView.swift`
- `Catinder/Presentation/Components/AccessibilityID.swift`: all identifiers as constants in the app. UI tests use literal strings in `Screens.swift`, as the staff tests do.
- Tests: XCUITests for every identifier, hittability while loading and after a failure, tab selection on launch
