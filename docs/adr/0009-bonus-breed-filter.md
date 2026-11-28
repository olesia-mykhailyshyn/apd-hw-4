# ADR-0009: Bonus breed filter — controls, selection label, loading rule, persistence

- **Status:** Accepted (decision by the student, 2026-11-28)
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md "Optional bonus: breed filtering" (+4: selection, filtered next, persistence, favorites)

## Context

The bonus adds three controls on discovery: `breed.all`, `breed.tabby`, `breed.siamese`. Selecting one requests a cat with `nil`, `"tabby"` or `"siamese"`. The accessibility value of `breed.selection` must be `all`, `tabby` or `siamese`. Next and retry use the active filter. The filter persists across relaunch, and `CATINDER_RESET=1` restores `all`. Filtering never removes favorites.

`FixtureCatService` already keeps a separate sequence per filter (`indexByBreed`): tabby → milo, leo, milo…; siamese → luna, luna…; all → milo, luna, leo…. Switching filters therefore means calling `nextCat(breedID:)` on the **same** service instance; the service is never recreated. A relaunch creates a new service, so each filter starts again at its first cat.

Each bonus category is all-or-nothing, so every bonus identifier must be reliably visible to XCUITest.

## Decisions

### D1. Controls: three `Button`s styled as segments/capsules

Options: (A) SwiftUI `Picker` with `.segmented` style; (B) three buttons in a row; (C) a spike to test A first.

**Chosen: B.** Accessibility identifiers on individual segments of a SwiftUI segmented `Picker` do not reliably reach XCUITest, and losing them would cost all four bonus points. Buttons give guaranteed identifiers. The selected button gets the `.isSelected` accessibility trait and a filled style, so VoiceOver and sighted users both see the selection. The visual style follows Apple's segmented look (ADR-0007).

### D2. `breed.selection` is a visible label

Options: (A) a visible label such as "Showing: Tabby" with identifier `breed.selection` and value `tabby`; (B) identifier and value on a container around the buttons.

**Chosen: A.** It helps users as well as tests. A container with its own identifier can merge or hide its children's identifiers in SwiftUI, which risks breaking D1.

### D3. Tapping the already active filter requests the next cat for it (amended)

Options: (A) no-op; (B) start a new request.

**First choice: A**, matching the iOS segmented control, which does not fire when the selected segment is tapped again.

**Amended to B (2026-11-28, AI critique point 2, accepted by the student).** The spec says "Selecting a filter requests a cat"; it does not say "changing". If the grader taps `breed.all` while `all` is active and waits for a new cat, A fails the bonus. The literal wording of the assignment wins over a platform habit. While a request is pending, re-tapping the active filter reuses that pending request instead of starting a second one.

### D4. Filter controls are disabled while a request is loading

Options: (A) disable them, like next and favorite; (B) cancel the current request and start a new one.

**Chosen: A.** The assignment allows only one request in flight. Cancel-and-restart is error-prone, especially in the 30-second `loading` scenario. Filters are not navigation controls, so the rule that navigation stays available while loading does not apply to them.

### D5. Persistence: its own small store, separate from favorites

Options: (A) its own key/file holding the raw value (`"all"`, `"tabby"`, `"siamese"`); (B) stored together with favorites.

**Chosen: A**, behind the `BreedPreferenceStoring` protocol (ADR-0002). Favorites and filter are unrelated data with different shapes. Reset calls `clear()` on both stores. A missing or unknown stored value falls back to `all`. First implemented with a `UserDefaults` key; moved to its own atomically written file (`breed-filter.json`) together with favorites when ADR-0005 changed storage (AI critique point 5).

### D4 amendment (2026-11-28, student decision): filter taps during loading are queued, not dropped

Rereading the spec: "disable next, favorite and retry as applicable during loading" does not list the breed controls. If the grader taps a filter while the first cat is still loading (1 s), a disabled button would swallow the tap, `breed.selection` would stay `all`, and the all-or-nothing "Bonus: selection" category would fail. The independent AI critique raised the same risk.

New behaviour:
- Filter buttons are always enabled.
- Selecting a different filter updates and saves `filter` immediately, so `breed.selection` changes at once.
- If no request is pending, a request for the new filter starts right away.
- If a request is pending, nothing else starts. Each request remembers the filter it was made for. When it finishes and the current filter differs, its result is dropped and one request for the current filter starts. Several taps during one request produce one request for the last filter. Switching away and back during the same request keeps its result.
- Still only one request in flight (ADR-0004).

Tests: `selectWhileLoadingIsQueued`, `lastFilterWins`, `switchBackDuringLoading` (unit), `testFilterTapDuringLoadingUpdatesSelection` (UI, `loading` scenario).

## Behaviour summary

| Action | Result |
|---|---|
| Launch, no stored filter / reset | filter `all`, first request `nextCat(breedID: nil)` |
| Launch, stored `tabby` | filter `tabby`, first request `nextCat(breedID: "tabby")` → milo |
| Tap a different filter (not loading) | save filter, update `breed.selection`, request with new filter |
| Tap the active filter | request the next cat for it (D3 amended) |
| Tap a different filter while loading | save filter, update `breed.selection` at once; request for it starts when the pending one finishes (D4 amendment) |
| Next / retry | request with active filter |
| Any filter change | favorites unchanged |

## Consequences

**We get:** reliable identifiers, a clear selected state, no concurrent requests, a simple persistence path.

**We pay:** a small custom segment component instead of the system `Picker`; each request remembers its filter.

## Where in code

- `Catinder/Domain/BreedFilter.swift`: `enum BreedFilter: String { all, tabby, siamese }` with `breedID: String?`
- `Catinder/Data/FileBreedPreference.swift`
- `Catinder/Presentation/Discovery/BreedFilterBar.swift` (stacks the capsules vertically at large text sizes)
- `DiscoveryViewModel.select(_:)`, plus `next()` and `retry()` using `filter.breedID`
