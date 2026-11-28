# Plan

## Goal

Catinder: a two-screen iOS app (discovery and favorites) that passes the staff XCUITest grader for all base categories (12 points) and the breed-filter bonus (4 points), built with a clear, testable architecture.

## Design

All decisions are recorded as ADRs in `docs/adr/`:

| ADR | Decision |
|---|---|
| 0001 | SwiftUI screens hosted in the UIKit starter |
| 0002 | MVVM with `@Observable`, four layers, SOLID mapping |
| 0003 | Composition root: launch configuration, one service per launch, reset, first request once |
| 0004 | One request in flight, owned by the view model |
| 0005 | Favorites persisted as an atomically written JSON file on every change |
| 0006 | UIKit tab bar, accessibility contract, unavailable actions not rendered |
| 0007 | Apple HIG visual design |
| 0008 | Test strategy: Swift Testing unit tests + XCUITest flows |
| 0009 | Bonus breed filter |

## Milestones

Each block ends with the README test command green.

1. **Docs**: ADRs and this plan.
2. **Foundation**: domain types, persistence stores, launch configuration, composition root; unit tests for configuration and stores.
3. **Discovery**: view model, discovery screen, tab bar; unit tests for loading, single request, failure and retry; UI tests for loading and next.
4. **Favorites**: favorites model and screen; unit tests for idempotency, order and persistence; UI tests for favorites and relaunch.
5. **Bonus**: breed filter bar, filter persistence; unit and UI tests.
6. **Evidence**: independent AI design critique, README, worklog, submission.

## Acceptance criteria

- Loading: `cat.loading` visible before success; next/favorite not hittable while loading; first cat `milo` with `cat.image`; fail-first → retry → `milo`.
- Next: `luna`, `leo`, `milo` in order.
- Favorites: empty state, idempotent add, insertion order, remove, navigation keeps discovery unchanged.
- Persistence: added cats survive relaunch; removed cats stay removed.
- Navigation: discovery selected at launch; all identifiers present and hittable.
- Bonus: filter selection values, filtered sequences, filter persistence, favorites unchanged by filtering.
- Starter tests unchanged and passing; own unit and UI tests passing.
- No network access; fixture source unchanged.
