# Homework 4 — Catinder

Build a two-screen iOS cat discovery and favorites app. Read [TASKS_AND_GRADES.md](TASKS_AND_GRADES.md) for the exact offline fixture, accessibility contract, scoring, and bonus. This starter only launches a placeholder; implementing the screens is your assignment.

Required environment: Xcode 26.3 and an iPhone 17 simulator with an installed iOS 26 simulator runtime. Run:

```sh
xcodebuild -project Catinder.xcodeproj -scheme Catinder -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/catinder-derived -parallel-testing-enabled NO test
```

Complete `PLAN.md` and `AGENT_WORKLOG.md`; document your testing and agent use. Add your own tests. Submit the repository URL and commit SHA as described in [SUBMISSION.md](SUBMISSION.md). CI uses the same test intent as the command above. Grading uses additional staff-owned tests and no live network.

## Implementation notes

Two tabs: **Discover** (one cat at a time, breed filter) and **Favorites**. SwiftUI screens with MVVM and `@Observable`, hosted in the UIKit starter. Design decisions: [`docs/adr/`](docs/adr/). Plan: [`PLAN.md`](PLAN.md). Independent critique: [`docs/ai-critique.md`](docs/ai-critique.md).

### How to verify

1. Run the test command above (about 3 minutes; UI tests use the real fixture delay).
2. Manually: run the `Catinder` scheme with environment variable `CATINDER_SCENARIO` = `success`, `loading` or `fail-first`; add `CATINDER_RESET=1` to start clean.

| Folder | Contents |
|---|---|
| `Catinder/App` | launch configuration, composition root, tab bar |
| `Catinder/Domain` | breed filter, discovery state, storage protocols |
| `Catinder/Data` | atomic JSON file stores |
| `Catinder/Presentation` | view models and SwiftUI screens |
| `CatinderTests` | Swift Testing unit tests |
| `CatinderUITests` | XCUITest flows and screen objects |
