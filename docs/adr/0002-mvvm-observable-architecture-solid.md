# ADR-0002: MVVM with `@Observable`, layered architecture and SOLID

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md "choose your architecture"; Required behavior 1–4; "Keep the `CatService`, `Cat`, and `FixtureCatService` interfaces … you may add other services and your own application types"

## Context

The assignment does not prescribe an architecture, but it sets constraints that shape one:

1. `Cat`, `CatService` and `FixtureCatService` are fixed. The app must build around the `CatService` protocol.
2. One **new** `FixtureCatService` per launch, `failFirst: true` only for `CATINDER_SCENARIO=fail-first`. Retry, next and filter changes use the **same instance**. Something must own the service for the whole launch.
3. Only one request in flight; next, favorite and retry are disabled while loading; the UI stays responsive.
4. Favorites (IDs and cat data) persist across termination and relaunch; `CATINDER_RESET=1` clears them first.
5. Both screens see the same favorites; switching screens must not change them or start a request.

The student requires a clean architecture that follows SOLID, applied deliberately and not mechanically.

Terms:
- **MVVM**: Model–View–ViewModel. The ViewModel holds screen state and actions, has no UI code, and the View only renders it.
- **`@Observable`**: Swift macro (Observation framework, iOS 17+). SwiftUI records which properties a `body` reads and re-renders only those views when the properties change. No `@Published` and no manual reload.

## Options — presentation pattern

### A) MVC in SwiftUI ("logic in the view")

State and service calls live in `@State` inside views. Least code, but business rules (one request at a time, retry, filters) are untestable without UI and mixed with layout.

### B) MVVM with `ObservableObject` + `@Published`

Testable, but the older API: every property must be marked, and any change re-renders the whole view. Combine dependency.

### C) MVVM with `@Observable` view models

Testable like B. Fine-grained updates, no property annotations, and it works directly with `@MainActor` and `async/await`.

## Decision

**C, inside a four-layer structure with constructor injection.**

```
App (composition root)    SceneDelegate, LaunchConfiguration, AppContainer,
                          MainTabBarController (UIKit tabs, ADR-0006)
        │ creates concrete objects once, passes them down
Presentation (SwiftUI)    DiscoveryView, BreedFilterBar, FavoritesView
        │ owns / observes
ViewModels / models       DiscoveryViewModel, FavoritesModel   (@Observable, MainActor)
        │ depend only on protocols
Domain                    Cat, CatService (starter), BreedFilter, DiscoveryState,
                          FavoritesPersisting, BreedPreferenceStoring
        ▲ implemented by
Data                      FixtureCatService (starter, unchanged),
                          JSONFileStore, FileFavoritesStore, FileBreedPreference
```

### Responsibilities

| Type | Responsibility |
|---|---|
| `LaunchConfiguration` | Parses `CATINDER_SCENARIO` and `CATINDER_RESET` from the process environment into a value. Nothing else. |
| `AppContainer` | Composition root: applies reset, creates exactly one `FixtureCatService(failFirst:)`, the stores and the models. |
| `DiscoveryState` | `enum { loading, loaded(Cat), failed }`. One value, so contradictory screens are impossible. |
| `DiscoveryViewModel` | Discovery rules: first request on start, `next()`, `retry()`, `select(filter)`; ignores next/retry/favorite while loading; reads and saves the active filter through `BreedPreferenceStoring`. |
| `FavoritesModel` | The single shared, ordered favorites list: `add` (idempotent, appends), `remove`, `contains`. Writes every change through `FavoritesPersisting`. |
| `FileFavoritesStore` | `[Cat]` as an atomically written JSON file; array order = insertion order (ADR-0005). |
| `FileBreedPreference` | The active filter as a raw string in its own file (ADR-0009). |
| Views | Render state, attach accessibility identifiers and values, forward taps. No business rules. |

### SOLID mapping

| Principle | Where it shows |
|---|---|
| **S**ingle responsibility | Environment parsing, object creation, screen rules, shared favorites, persistence and rendering are separate types (table above). `DiscoveryViewModel` does decide *when* to save the filter, but the saving itself is in a separate store. |
| **O**pen/closed | A real network service would be one more `CatService` conformer, and no view model changes. A new breed is one new `BreedFilter` case. |
| **L**iskov substitution | Any `CatService` that keeps the protocol's contract (return a cat or throw) can replace another: the app uses `FixtureCatService`, unit tests use `ControllableCatService`, and the view model needs no change. The same holds for `FavoritesPersisting` (file store in the app, in-memory in tests). |
| **I**nterface segregation | Small, consumer-shaped protocols: `FavoritesPersisting { load(); save(_:); clear() }`, `BreedPreferenceStoring { load(); save(_:); clear() }`. No catch-all "Storage". |
| **D**ependency inversion | View models receive their service and stores as protocols through `init`. Concrete wiring is concentrated in the App layer (`AppContainer` builds services and models; `MainTabBarController` hosts the concrete SwiftUI screens). One deliberate exception: `DiscoveryViewModel` takes the concrete `FavoritesModel` (see below). |

### Considered and rejected (avoid over-engineering)

- **A protocol for `FavoritesModel`.** It is a plain in-memory model whose side effects already go through the injected `FavoritesPersisting`. Tests use the real model with in-memory persistence, so another abstraction would add indirection without new substitution.
- **Coordinators or routers.** Two tabs need no navigation abstraction; the tab bar controller keeps both screens alive.
- **A use-case/interactor layer.** The rules are small enough for the view model; another layer would only forward calls.
- **Singletons (`.shared`).** Hidden dependencies and state leaking between tests.
- **Third-party DI frameworks.** Manual `init` injection is shorter and easy to explain.

## Why

- Every grader rule about state maps to a method or property on a view model, which unit tests can check without a simulator (ADR-0008).
- The composition root guarantees "one new service per launch, chosen by scenario" in exactly one place.
- One shared `FavoritesModel` guarantees both tabs show the same list in insertion order.
- `@Observable` plus the state enum keeps the UI in sync without manual code.

## Consequences

**We get:** testable rules, one place for wiring, UI that cannot contradict state, and a clear SOLID story for the defence.

**We pay:** more files than a single-view solution; protocols for two stores; the student must learn `@Observable`, `@State` and `@Environment`.

**Follow-ups:** concurrency details (ADR-0004), persistence format and reset (ADR-0005), navigation and accessibility (ADR-0006), test layers (ADR-0008).

## Where in code

- `Catinder/App/`: `CatinderApp.swift`, `SceneDelegate.swift`, `LaunchConfiguration.swift`, `AppContainer.swift`, `MainTabBarController.swift`
- `Catinder/Fixtures.swift`: starter file, left at its original path and unchanged
- `Catinder/Domain/`: `BreedFilter.swift`, `DiscoveryState.swift`, `Persistence.swift` (protocols)
- `Catinder/Data/`: `JSONFileStore.swift`, `FileFavoritesStore.swift`, `FileBreedPreference.swift`
- `Catinder/Presentation/`: `Discovery/`, `Favorites/`, `Components/`
