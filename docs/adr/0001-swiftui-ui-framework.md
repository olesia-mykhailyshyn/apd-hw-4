# ADR-0001: SwiftUI as the UI framework, hosted in the UIKit starter

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md "You may use UIKit or SwiftUI"; Required behavior 1–5; grading categories "Loading and recovery", "Navigation and accessibility"

## Context

Catinder has two screens (discovery and favorites). The assignment allows UIKit or SwiftUI. The starter is UIKit: `CatinderApp` (`UIApplicationDelegate`) and `SceneDelegate`, which builds a placeholder `UIViewController` inside a `UINavigationController`.

What the grader needs from the UI:

- exact accessibility identifiers (`cat.loading`, `cat.image`, `cat.name`, `cat.error`, `cat.retry`, `cat.next`, `cat.favorite`, `nav.discovery`, `nav.favorites`, `favorites.empty`, `favorite.<id>`, `favorite.remove.<id>`, bonus `breed.*`);
- accessibility *values* on `cat.name`, `favorite.<id>` and `breed.selection`;
- strict state rules: while loading, `cat.image` and `cat.name` are hidden and next/favorite are not hittable; on failure, error and retry are shown.

Most of the grade depends on the screen always matching the current state. A mismatch (loading indicator and old cat name visible at the same time) fails a whole all-or-nothing category.

Project facts: deployment target iOS 18.0, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, filesystem-synchronized groups. The `Catinder` scheme and `CatinderUITests` target must stay.

## Options

### A) UIKit (as in HW3)

- Known from HW3; full control over every view.
- Every state change needs manual view updates (`isHidden`, `text`, `isEnabled`) for each element. Forgetting one line breaks a grader assertion.
- More code for two screens: table view data source, tab bar setup, Auto Layout.

### B) SwiftUI, hosted by the existing `SceneDelegate` through `UIHostingController`

- The view is a function of state: `body` renders from one `DiscoveryState` value, so loading and loaded cannot be shown together.
- Works natively with `@Observable` (ADR-0002) and Swift concurrency (ADR-0004).
- Accessibility modifiers (`.accessibilityIdentifier`, `.accessibilityValue`, `.accessibilityAddTraits`) are declarative and sit next to the element.
- Keeps the starter's app delegate, scene delegate, scheme and targets untouched; only the root view controller changes.
- New for the student (first SwiftUI project).

### C) Pure SwiftUI app lifecycle (`@main struct CatinderApp: App`)

- Same benefits as B.
- Requires replacing the starter's `UIApplicationDelegate` and scene configuration. This is more change to grader-facing project structure for no behavioural gain.

## Decision

**B.** The screens are written in SwiftUI. `SceneDelegate` keeps creating the window. Each screen is hosted in a `UIHostingController` inside a UIKit tab bar controller (ADR-0006 explains why the tab container is UIKit).

## Why

- The grader checks state-dependent visibility. Declarative rendering from a single state enum removes a whole class of "forgot to hide X" bugs.
- `@Observable` view models (ADR-0002) only make sense with SwiftUI.
- Hosting inside the starter keeps the project shape the grader relies on.
- HW3 already covered UIKit/MVC; HW4 adds SwiftUI/MVVM, which gives a clear comparison to defend.

## Consequences

**We get:**
- less UI code and no manual view syncing;
- UI that always matches the view model state.

**We pay:**
- learning SwiftUI concepts (`body`, view modifiers, `.onAppear` / `.onChange`, `@ScaledMetric`, how observation re-renders views);
- SwiftUI accessibility has edge cases: for example, identifiers on segmented `Picker` items are unreliable, so the bonus uses plain buttons (ADR-0009), and containers can merge child elements. Every identifier is checked by our own XCUITests (ADR-0008).

**Rejected:**
- **A:** manual state syncing is the main risk for an all-or-nothing grader.
- **C:** changes starter structure without benefit.

## Where in code

- `Catinder/App/SceneDelegate.swift`: builds the tab bar controller with hosted SwiftUI screens, replacing the placeholder.
- `Catinder/Presentation/**`: all SwiftUI views.
