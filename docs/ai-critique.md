# Independent AI design critique

- **Date:** 2026-11-28
- **Reviewer:** a fresh Claude agent with no access to our conversation. It read `TASKS_AND_GRADES.md`, `README.md`, all ADRs, `PLAN.md`, every Swift file and `artifacts/test-run.log`, read-only.
- **State reviewed:** first complete implementation (23 unit + 11 UI tests green).
- **Decisions:** made by the student, point by point. Fixes were then applied and the full test command re-run.

## Prompt (summary)

> You are an independent, skeptical senior iOS reviewer. Read the assignment and how the hidden staff XCUITest grader scores it, then the ADRs, plan, app code and tests. Find the weakest points, in priority order: (1) ways the grader could fail a category, (2) requirements violated or questionably interpreted, (3) concurrency/state bugs, (4) ADRs contradicting code or each other, SOLID overclaims, (5) test gaps, (6) HIG/accessibility. No praise, no invented requirements. For each point: severity, location, problem, failure scenario, fix. Say when something is a guess.

## Points and decisions

| # | Severity | Point (short) | Decision | What changed |
|---|---|---|---|---|
| 1 | high | Filter buttons were disabled during every request, though the spec only lists next, favorite and retry. A filter tap during the first 1 s load would be dropped and fail "Bonus: selection". | **Accepted** | Filters always enabled. A tap during loading updates `breed.selection` at once; the request for it starts when the pending one finishes. Still one request in flight. ADR-0009 D4 amended. Unit + UI tests added. |
| 2 | med-high | Tapping the active filter did nothing, but the spec says "Selecting a filter requests a cat". | **Accepted** | Every tap requests the next cat for that filter (reusing a pending request while loading). ADR-0009 D3 amended. |
| 3 | medium | "A disabled button is still hittable", the reason for removing next/favorite during loading, was never tested. | **Accepted as a check** | Spike on the iOS 26.5 simulator: disabled buttons **are** reported hittable (the loading UI test failed). Removal kept; evidence recorded in ADR-0006 D2. |
| 4 | medium | State-change animation could leave the old `cat.name` on screen next to `cat.loading` during the fade (reviewer's guess). | **Accepted** | Animation removed. New UI test: right after next, name and image are gone. ADR-0007 updated. |
| 5 | medium | No evidence that `UserDefaults` writes survive an immediate `terminate()`. | **Accepted** | Favorites and filter now stored as JSON files written with `.atomic` (complete before `save` returns). Protocols unchanged. ADR-0005 rewritten, ADR-0009 D5 updated. |
| 6 | medium | `isLoading` derived from `inFlight` looked like a second source of truth, which ADR-0004 rejects. | **Partly accepted** | After point 1 the views no longer read `isLoading`; it is internal "a task exists". ADR-0004 wording and code sample fixed. |
| 7 | medium | Several ADRs described code that does not exist (`ContentUnavailableView`, `.task`, label texts, `Fixtures.swift` path, test and helper names). | **Accepted** | Reconciliation pass over all ADRs. |
| 8 | med-low | SOLID claims overstated ("only `AppContainer` names concrete types"; Liskov stated as a test fact). | **Accepted** | ADR-0002 table rewritten to what holds: concrete wiring concentrated in the App layer; one stated exception. |
| 9 | med-low | Test gaps: favorite while loading/failed; launch without scenario; next/favorite absent after failure; "actions unavailable" test never called the actions. Real-time 4 s fixture test contradicts ADR-0008. | **Accepted (4 gaps); refuted (4 s test)** | Tests added for all four gaps. The real-fixture test is a deliberate integration test of the fixture contract; ADR-0008 now lists it as such. |
| 10 | low-med | The grader might query other element types (`otherElements`, `cells`) — reviewer's guess. | **Refuted** | The spec says "an element"; our types follow the natural control (text → static text, spinner → activity indicator). Duplicating identifiers to guess queries would make them ambiguous. Reason recorded in ADR-0006 D4. |
| 11 | low-med | Fixed sizes and no scrolling, while ADR-0007 claimed Dynamic Type support. | **Accepted** | `@ScaledMetric` sizes, scrolling discovery screen, `ViewThatFits` for capsules and buttons, accessibility-size preview, simulator screenshot at large text. |
| 12 | low | VoiceOver silent on state changes; "Milo, milo" read twice. | **Partly accepted** | State changes announced. The double reading is refuted: the spec requires the ID as the accessibility value. |
| 13 | low | CI runner (`macos-15`, Xcode 26.3, iPhone 17) may not exist (reviewer's guess). | **Partly accepted** | Not changing the staff workflow; CI result after push is recorded honestly in `AGENT_WORKLOG.md`. |

## Outcome

After the fixes the README test command passes: 27 Swift Testing unit tests, 13 own UI tests and both starter tests (42 total). See `artifacts/test-run.log`.
