# ADR-0005: Favorites persistence — atomic JSON file, write on every change

- **Status:** Accepted (decision by the student, 2026-11-28; storage changed from UserDefaults to a file after the AI critique, see "History")
- **Date:** 2026-11-28
- **Homework item:** TASKS_AND_GRADES.md Required behavior 3 and 4; grading category "Persistence" (2 points); "How the grader runs the app" (`CATINDER_RESET`)

## Context

- Favorite IDs **and their displayed cat data** must survive termination and relaunch. "Do not rely on UI-test process memory."
- Order is insertion order, earliest first. Remove-then-save appends at the end. Saving an already saved cat changes nothing.
- The grader relaunches without `CATINDER_RESET` and checks both retained and removed cats.
- `CATINDER_RESET=1` (first launch of a scenario only) clears favorites before the first screen. Relaunching alone must never erase them.
- The grader ends the app with `XCUIApplication.terminate()`, possibly milliseconds after a tap. Lifecycle callbacks such as `sceneDidEnterBackground` may not run.

## Decisions

### D1. Storage: `[Cat]` as JSON in a file in Application Support, written atomically

Options: (A) `UserDefaults` + `JSONEncoder`; (B) JSON file in `Application Support/Catinder/`, written with `Data.write(to:options: .atomic)`; (C) SwiftData.

**Chosen: B.**
- `Data.write(…, .atomic)` writes a temporary file and renames it **before returning**. Once `save` returns, the data is on disk, so a kill right after a tap cannot lose it, and a kill during the write cannot leave a half-written file.
- `Cat` is already `Codable`, so the whole list is one `encode` / `decode`. Array order *is* insertion order.
- Full `Cat` values (not only IDs) are stored, so the displayed data (breed, image name) survives relaunch without asking the service again.
- One small generic `JSONFileStore<Value>` serves both favorites and the bonus filter (ADR-0009 D5).

A was the first choice. The AI critique pointed out that our claim "UserDefaults hands each write to the preferences daemon right away" had no source, and that one green relaunch test does not rule out a race with `terminate()`. Rather than rely on undocumented timing, we switched to a write that completes synchronously. C is overkill for at most three items (model container, schema, separate order field).

### D2. Write immediately on every change

`FavoritesModel.add` and `remove` call `persistence.save(list)` right after updating the in-memory list. Nothing waits for backgrounding.

### D3. Unreadable or missing data falls back to an empty list

If the file is missing or cannot be decoded, `load()` returns `[]` instead of crashing. The next save overwrites it.

### D4. Business rules live in `FavoritesModel`, not in the store

| Rule | Owner |
|---|---|
| idempotent add (same `id` → no change, no reorder) | `FavoritesModel.add` |
| append at the end, remove by `id` | `FavoritesModel` |
| encode / decode / write / delete file | `FileFavoritesStore` → `JSONFileStore` |

The rules are unit-tested with an in-memory `FavoritesPersisting` (ADR-0008).

### D5. Test isolation through an injected directory

`AppContainer(storageDirectory:)` defaults to `Application Support/Catinder`. Unit tests pass a fresh temporary directory and delete it afterwards, so tests never touch app data. UI tests use `CATINDER_RESET=1` on the first launch, as the grader does.

## Consequences

**We get:** persistence that does not depend on timing; one storage mechanism for both stored values; rules testable without disk.

**We pay:** a few lines of file handling (directory creation, ignoring write errors silently; a failed write would show up as a lost favorite, which our UI relaunch test would catch).

## History

- 2026-11-28: first version used `UserDefaults` (D1-A). Changed to D1-B after AI critique point 5 (accepted by the student). The `FavoritesPersisting` protocol did not change, only the conforming class. This is the open/closed seam from ADR-0002 in practice.

## Where in code

- `Catinder/Domain/Persistence.swift`: `FavoritesPersisting`
- `Catinder/Data/JSONFileStore.swift`, `Catinder/Data/FileFavoritesStore.swift`
- `Catinder/Presentation/Favorites/FavoritesModel.swift`
- `AppContainer`: reset → `clear()` before `FavoritesModel` loads (ADR-0003)
- Tests: `FavoritesTests.swift` (`FavoritesModelTests`, `PersistenceTests`: round-trip with order, corrupt file); UI `testFavoritesSurviveRelaunchAndRemovalsStick` (tap, then immediate terminate)
