# ADR-0004: Concurrency — one request in flight, owned by the view model

- **Status:** Accepted (decision by the student, 2026-11-28; D2 refined while writing, see "Refinement")
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md Required behavior 1–3 ("Only one request may be in flight at a time; disable next, favorite and retry as applicable during loading", "Navigation controls must remain available while a request is pending", "The UI must remain responsive")

## Context

`CatService.nextCat(breedID:)` is `async throws`. The fixture waits 1 s per request (30 s in `loading`) using `Task.sleep`, which suspends without blocking the main thread. The project uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, so the view models and `FixtureCatService` run on the main actor.

Requirements:

- at most one request at a time, also with fast double taps;
- next, favorite, retry (and the bonus filters, ADR-0009) disabled while loading;
- tab navigation stays usable during a request, and leaving the tab must not cancel or restart the request;
- while loading, `cat.image` and `cat.name` are hidden: no stale cat is shown.

## Decisions

### D1. State is one enum; `.loading` carries no cat

```swift
enum DiscoveryState: Equatable { case loading, loaded(Cat), failed }
```

While loading, the screen shows only `cat.loading`; the previous cat is not displayed. This follows directly from the requirement and from ADR-0002.

### D2. The view model owns the request task; view actions are synchronous

```swift
@Observable final class DiscoveryViewModel {
    private(set) var state: DiscoveryState = .loading
    @ObservationIgnored private(set) var inFlight: Task<Void, Never>?

    var isLoading: Bool { inFlight != nil }

    func next() {                      // called directly from a Button
        guard !isLoading else { return }
        state = .loading
        inFlight = Task { … }          // set before any suspension point
    }
}
```

- `start()`, `next()`, `retry()` and `select(_:)` are plain synchronous methods. They check the guard and set `.loading` immediately, then start one `Task` stored in `inFlight`.
- The main actor runs these methods one at a time, and `inFlight` is assigned before the method returns. A second tap therefore always sees `isLoading == true` and returns, so a second request cannot start. This is the primary guarantee, and unit tests check it.
- `isLoading` means "a request task exists" and is derived from `inFlight`. `state` is what the screen renders. Views read only `state`, never `isLoading`, so the screen has a single source of truth.
- Disabled buttons in the UI are a second line of defence for users and for the grader's "not hittable" assertion (exact mechanism in ADR-0006).

### D3. Requests are not cancelled

Nothing in the assignment asks for cancellation. A request always finishes as `.loaded(cat)` or `.failed`. A filter change during loading does not cancel either: the request finishes, its result is dropped if it belongs to another filter, and one request for the current filter starts (ADR-0009 D4).

### D4. Errors become `.failed`; retry uses the same service and filter

Any thrown error, including the fixture's `failFirst` error, sets `.failed`. `retry()` follows the same path as `next()` with the active filter on the same service instance, so `fail-first → retry` returns milo.

## Refinement found while writing (D2)

The first plan was "views call `Task { await model.next() }` and `.task { await model.start() }`". Problem: SwiftUI **cancels** a `.task` when its view disappears. A tab's view disappears when the user opens favorites, so the first request would be cancelled mid-flight, `Task.sleep` would throw `CancellationError`, and the screen would wrongly show an error. Owning the `Task` inside the view model makes the request independent of view lifetime. The view calls the synchronous, idempotent `start()` from `.onAppear` (ADR-0003 D4).

## Consequences

**We get:** a strict single-request rule enforced in one testable place; requests that survive tab switches; no blocked main thread.

**We pay:** tests wait for the stored task (`await model.inFlight?.value`). `inFlight` is `private(set)` partly for this reason, a small concession to testability.

**Rejected:**
- awaiting actions from views (`Task { await … }`): the guard still works, but view-owned tasks are easy to cancel by accident;
- cancel-and-restart on new actions: unnecessary complexity and risky in the 30-second scenario;
- a separate stored `Bool isLoading` next to the state: two values to keep in sync. `isLoading` is computed from `inFlight` instead and is used only inside the view model.

## Where in code

- `Catinder/Domain/DiscoveryState.swift`
- `Catinder/Presentation/Discovery/DiscoveryViewModel.swift`: `start()`, `next()`, `retry()`, `select(_:)`, `inFlight`
- Tests: `DiscoveryViewModelTests`: double `next()` → one service call; next/retry/favorite during loading do nothing; failure → `.failed`; retry → next result; UI `testNextHidesPreviousCatImmediately` (no state-change animation keeps the old cat on screen, ADR-0007)
