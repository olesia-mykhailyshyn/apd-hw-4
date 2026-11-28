# ADR-0003: Composition root — launch configuration, service selection, reset, first request

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md "How the grader runs the app"; Required behavior 1 and 3 ("`nav.discovery` returns to discovery without starting another request")

## Context

The grader controls the app through launch environment variables:

| Variable | Required behaviour |
|---|---|
| `CATINDER_SCENARIO=success` / `loading` | a **new** `FixtureCatService(failFirst: false)` |
| `CATINDER_SCENARIO=fail-first` | a **new** `FixtureCatService(failFirst: true)` |
| no scenario | must work offline; using the same fixture service is allowed |
| `CATINDER_RESET=1` | clear persisted favorites (and the bonus filter) **before the first screen is shown** |
| no reset flag | keep everything; never erase data just because the app relaunched |

The `loading` scenario's 30-second delay is implemented inside `FixtureCatService` itself, so the app only chooses `failFirst`.

Two further rules shape the design:

- Retry, next and filter changes must use the **same** service instance for the whole launch.
- Returning to discovery must **not** start a request. In SwiftUI, `.task` / `.onAppear` can run again when a tab reappears, so "the view triggers the first request" alone is not safe.

## Decisions

### D1. `LaunchConfiguration` parses the environment into a value

```swift
struct LaunchConfiguration {
    enum Scenario { case success, loading, failFirst, none }
    let scenario: Scenario
    let shouldReset: Bool
    init(environment: [String: String] = ProcessInfo.processInfo.environment)
}
```

Unknown or missing scenario values map to `.none`. The type takes a dictionary, so unit tests pass their own environment without touching the process (SRP, testability).

### D2. `AppContainer` is the single composition root

Created once in `SceneDelegate.scene(_:willConnectTo:options:)`. In this order:

1. Build the stores (`FileFavoritesStore`, `FileBreedPreference`) in the storage directory (ADR-0005).
2. If `shouldReset`, call `clear()` on both, **before** any model reads them.
3. Create exactly one `FixtureCatService(failFirst: scenario == .failFirst)`.
4. Create `FavoritesModel` (loads the persisted list) and `DiscoveryViewModel` (gets the service, the favorites model and the filter store).
5. Build `MainTabBarController` (ADR-0006) with one `UIHostingController` per tab and pass each SwiftUI screen its models.

Concrete wiring stays in the App layer (ADR-0002, dependency inversion).

### D3. No scenario → `FixtureCatService(failFirst: false)`

Options: (A) the same fixture service; (B) a separate offline mock; (C) a live network service.

**Chosen: A.** It is explicitly allowed, works offline and needs no extra code. C is excluded: grading never uses the network, and the assignment forbids network access in test scenarios.

### D4. The first request starts exactly once, guarded in the view model

Options: (A) the view calls `model.start()` from `.onAppear`, and `start()` is idempotent through a `hasStarted` flag; (B) `AppContainer` starts the request after creating the view model.

**Chosen: A.** The rule "the first request happens once per launch" lives in `DiscoveryViewModel`, where a unit test can check it: calling `start()` twice results in one service call. Tab switches can trigger `.onAppear` again without side effects. (`.onAppear` rather than `.task`: `start()` is synchronous, and `.task` would add a view-owned task that SwiftUI cancels on disappear, see ADR-0004.)

## Consequences

**We get:** one place that interprets the grader's contract; reset that cannot race with the first screen; environment parsing that is testable without launching the app; no extra request on tab switches.

**We pay:** a small `hasStarted` flag; `SceneDelegate` grows by a few lines.

**Rejected:** a singleton service (hidden state, cannot be renewed per launch in tests); reading the environment inside views or view models (spreads the grader contract across the code).

## Where in code

- `Catinder/App/LaunchConfiguration.swift`
- `Catinder/App/AppContainer.swift`
- `Catinder/App/SceneDelegate.swift`
- `DiscoveryViewModel.start()`
- Tests: `LaunchConfigurationTests` (each scenario and reset value), `DiscoveryViewModelTests` (`start()` is idempotent)
