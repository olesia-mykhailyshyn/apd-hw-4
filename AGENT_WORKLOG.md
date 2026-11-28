# Agent worklog

I used Claude Code (Claude Opus 5.5) in VS Code as an assistant throughout this homework. I did not ask it to "build the app" in one prompt. Instead I discussed the task, the approaches and every architectural decision with it step by step, asked it to explain anything I was not sure about, and only then let it write code or documents for the option I had chosen. I reviewed the results, and I made all commits myself.

## 1. Understanding the task

- I started by asking the AI to explain the whole assignment: what exactly is required, how the hidden grader scores it, and what the bonus is.
- We went through the grader contract in detail: launch environment variables, the reserved `HW4GradingTests` file, exact accessibility identifiers and values, and "not hittable" during loading.
- I asked what I actually submit (repository URL + commit SHA, not a build) and how to set up my own repository from the course starter. I created the repository myself.
- I decided to follow Apple's Human Interface Guidelines and to record every significant decision as an ADR before writing code.

## 2. Architecture and patterns

- I asked for an explanation of MVC, MVVM and MVVM with `@Observable`: how they differ, where the logic lives, and how the view learns about changes. Then I asked what `@Observable` is and how it works under the hood (observation tracking, `@State`, `@Environment`, `@Bindable`, `@MainActor`).
- I chose SwiftUI with MVVM and `@Observable` (ADR-0001, ADR-0002). HW3 was UIKit/MVC, so this gives me a direct comparison.
- I asked whether the assignment sets any architecture requirements. It does not, but its constraints (one service per launch, one request at a time, real persistence) shape the design, and we listed them explicitly.
- I required a correct architecture that follows SOLID. I reviewed the layer diagram and the mapping of each SOLID principle to concrete types, and we agreed on what not to build (coordinators, use cases, singletons, DI frameworks) to avoid over-engineering.
- We discussed the composition root and the launch configuration (ADR-0003), how to guarantee only one request in flight (ADR-0004), persistence options (ADR-0005), navigation and accessibility risks (ADR-0006), visual design (ADR-0007) and the test strategy (ADR-0008). For each one I compared options with pros and cons and chose one.
- While discussing concurrency we found that SwiftUI cancels `.task` when a tab disappears, which would turn the first request into an error. We changed the plan before any code existed: the view model owns the task.

## 3. Review and changes

- Re-reading the spec we noticed that it does not ask to disable the breed controls while loading, so a grader tap could be lost. I decided to queue such a tap instead of dropping it.
- I ran an independent critique by a fresh AI agent that had none of our context. It returned 13 points. I went through each one and accepted 9, partly accepted 3 and refuted 1, with reasons (`docs/ai-critique.md`). The changes included: tapping the active filter now requests a cat (the literal spec wording), storage moved from UserDefaults to atomic file writes, no state animation, Dynamic Type support and VoiceOver announcements.
- To settle one open question I had a small experiment run: a disabled SwiftUI button is still hittable on iOS 26.5. This confirmed my decision not to render unavailable buttons.

## 4. Verification

- README command, iPhone 17 simulator, iOS 26.5, Xcode 26.5 (the assignment names 26.3): 27 Swift Testing unit tests, 13 own UI tests and 2 starter tests, all passing (`artifacts/test-run.log`).
- One UI test failed during development because of its own timing: the query waited long enough for the next cat to arrive. I moved that assertion to the 30-second loading test.
- Screenshots: `artifacts/01–05` (loading, discovery, error, dark mode, large text).
