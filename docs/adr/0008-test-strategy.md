# ADR-0008: Test strategy — rules first, two layers

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md "Add your own meaningful unit and UI tests for your app, including failure and persistence cases"; README "Add your own tests"

## Context

- The staff grader is a hidden XCUITest suite (`HW4GradingTests.swift`, class `HW4GradingTests`, copied into `CatinderUITests`). That file name and class name are reserved.
- Starter tests (`StarterTests.swift`, `StarterUITests.swift`) must keep passing and stay unchanged.
- The student's rule: **tests prove business rules and user-visible behaviour, not code structure.** Each test is named after a rule, uses Given/When/Then, and traces to a requirement in a comment.
- The real fixture waits 1 s per request (30 s in `loading`). Unit tests must not wait for real time.
- App code is `MainActor` by default; the test targets are not, so test types that touch view models are marked `@MainActor`.

## Decisions

### D1. Two layers

| Layer | Framework | Runs against | Purpose |
|---|---|---|---|
| Unit | **Swift Testing** (`@Test`, `#expect`, parameterized arguments) | view models, models, stores, launch configuration, with test doubles | prove each rule quickly and deterministically, including edge cases the UI cannot easily reach |
| Integration (one test) | Swift Testing | `DiscoveryViewModel` with the real `FixtureCatService` | prove the published sequence against the real fixture; deliberately waits ~4 s of real time (the only unit-target test that does) |
| UI / end-to-end | **XCTest / XCUITest** (Swift Testing does not drive UI) | the real app with the real fixture and launch environment, like the grader | prove the published scenarios end to end, including relaunch persistence |

### D2. Test doubles

- `ControllableCatService`: a `CatService` whose `nextCat` suspends until the test calls `succeed(with:)` or `fail()`. It records every call (`breedID`). This makes the `.loading` state and "only one request in flight" observable instantly.
- `InMemoryFavoritesPersistence`, `InMemoryBreedPreference`: protocol conformers for model tests.
- Store tests use a fresh temporary directory per test (`TemporaryDirectory`) and delete it afterwards.

### D3. Planned unit tests (rules)

| Rule (requirement) | Test |
|---|---|
| Scenario → service choice, reset flag (grader contract) | `LaunchConfiguration` parameterized over `success`, `loading`, `fail-first`, missing, unknown, `CATINDER_RESET` |
| First request on launch, exactly once (1, 3) | `start()` twice → one service call |
| Loading hides the cat (1) | after `next()`, state is `.loading` until the stub completes |
| One request in flight (1) | `next()` twice while loading → one call; next/retry/favorite during loading do nothing |
| Failure → error, retry → next result from same service (1, 2) | fail, then `retry()` → `.loaded(milo)`, two calls on the same stub |
| Favorite is idempotent (3) | add milo twice → `[milo]`; favorite after a failure does nothing |
| Insertion order; remove then add appends (3) | add milo, luna; remove milo; add milo → `[luna, milo]` |
| Every change is persisted (4) | after add/remove, persistence holds the same list |
| Favorites survive a new model (4) | new `FavoritesModel` over the same store loads the same list |
| Store round-trip and corrupt data (4) | a new model over the same directory reads the same list in order; a garbage file → `[]` |
| Bonus: filter passes `breedID` to next and retry | stub records `"tabby"` |
| Bonus: re-tapping the active filter requests the next cat | two calls with the same breed ID |
| Bonus: filter tap during loading is queued; last tap wins; switching back keeps the pending result | one request at a time |
| Bonus: filter persists, reset restores `all`, filter change keeps favorites | |

### D4. Planned UI tests (grader categories)

| Category | Scenario |
|---|---|
| Loading and recovery | `loading`: `cat.loading` visible, `cat.next` / `cat.favorite` not hittable, nav still hittable; `success`: first cat `milo` with `cat.image`; `fail-first`: error, next/favorite not hittable, retry → `milo`; no scenario: offline launch shows `milo` |
| Next cat | next ×3 → `luna`, `leo`, `milo`; right after next the old name and image are gone |
| Favorites | empty state; add, re-add, order, remove; back to discovery keeps the cat |
| Persistence | add two, terminate, relaunch (no reset) → both present; remove one, relaunch → still removed |
| Navigation and accessibility | discovery tab selected at launch, both tabs hittable |
| Bonus | filter selection values; filter tap during loading updates the selection; tabby `milo, leo, milo`; siamese `luna`; filter survives relaunch, reset → `all`; switching filters keeps favorites |

### D5. Screen objects for UI tests

`TabBar`, `DiscoveryScreen` and `FavoritesScreen` helpers wrap queries and waits (`waitForCat("milo")`, `waitForSelection("tabby")`, `row("milo")`, `remove("milo")`, `orderedIDs`). Tests read like the scenarios above, and identifiers live in one place. Test files: `CatinderUITests/CatinderFlowUITests.swift`, `CatinderUITests/Screens.swift`. The name `HW4GradingTests` is never used.

### D6. Gate

Every implementation block ends with the README command (`xcodebuild … -destination 'platform=iOS Simulator,name=iPhone 17' … test`) green before moving on. Failures are recorded honestly in `AGENT_WORKLOG.md`.

## Consequences

**We get:** fast, deterministic unit tests for every rule and end-to-end proof of each graded scenario.

**We pay:** UI tests take real fixture time (about 1 s per request plus relaunches), so the full run is slower; two test frameworks in one project.

**Not tested automatically:** pixel rendering of `cat.image` (only existence, like the grader) and network isolation (the app has no network code).

## Where in code

- `CatinderTests/`: `LaunchConfigurationTests.swift` (also `AppContainerResetTests`), `DiscoveryViewModelTests.swift`, `FavoritesTests.swift` (`FavoritesModelTests`, `PersistenceTests`), `TestDoubles.swift`
- `CatinderUITests/`: `CatinderFlowUITests.swift`, `Screens.swift`
