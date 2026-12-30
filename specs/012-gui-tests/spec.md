# Feature Specification: Automated GUI Tests

**Feature Branch**: `012-gui-tests`

**Created**: 2026-12-30

**Status**: Draft

**Input**: User description: "ajouter des tests de l'interface graphique" — scope confirmed by the user: all UI flows covered, tests run locally and in CI (headless), and the constitution is amended now to lift the temporary IHM-test exception.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Amend the constitution to reintroduce automated IHM testing (Priority: P1)

As a project contributor, I want the constitution's temporary exception (approved 2026-12-29) that defers automated IHM tests to be lifted, so that automated GUI tests are a first-class, constitution-compliant part of the development workflow instead of contradicting principle III.

**Why this priority**: The constitution explicitly states automated IHM testing is deferred "until automated IHM testing is explicitly reintroduced by a future constitution amendment". Without the amendment, this entire feature would violate the project's governing document. Governance requires amendments to be documented, approved, and include a migration plan.

**Independent Test**: Read the amended constitution and verify principle III no longer defers automated IHM tests, principle IV no longer mandates manual IHM validation as a substitute, and the amendment records its date, approval, and migration plan.

**Acceptance Scenarios**:

1. **Given** the current constitution with the 2026-12-29 temporary exception, **When** the amendment is applied, **Then** principle III requires automated tests for IHM rendering and navigation (subject to the same Test-First discipline as other components).
2. **Given** the amended constitution, **When** principle IV is read, **Then** integration testing requirements include automated IHM coverage, and documented manual validation scenarios become a supplement rather than a mandatory substitute.
3. **Given** the amendment, **When** the governance section is read, **Then** the amendment is documented with its date, approver, and migration plan (existing manual validation scenarios may be kept as supplementary documentation).

---

### User Story 2 - Run automated tests of the full player journey (Priority: P1)

As a developer, I want automated tests that drive the graphical interface through the complete player journey — home page, difficulty and language selection, a full game round (guesses, rejections, help letter, timer, abandon/quit confirmations), and end-of-round dialogs — so that UI regressions are caught without manual clicking.

**Why this priority**: This is the core requested capability. It delivers the main value: the UI is verified automatically, end to end.

**Independent Test**: Launch the GUI test suite and observe it start the application, navigate the home page, start a round, play through win and loss paths, and assert what is displayed at each step — all without human interaction.

**Acceptance Scenarios**:

1. **Given** the application at the home page, **When** the test selects a language and difficulty and starts a game, **Then** the game page is displayed with the expected zones (attempts indicator, discovered-letters row, definition, guess grid, message area, buttons).
2. **Given** a round in progress, **When** the test submits valid and invalid guesses, **Then** the displayed messages, discovered letters, and attempts counter match the game rules.
3. **Given** a round in progress, **When** the test uses the help feature, **Then** exactly one letter is revealed and the help indicator updates.
4. **Given** a round in progress, **When** the test triggers abandon and quit, **Then** the confirmation dialogs appear and the target word is never revealed on abandon.
5. **Given** a round that ends in win or loss, **When** the end-of-round dialog appears, **Then** the target word and definition are displayed and the available actions (replay, home, quit) work.
6. **Given** any player-facing string under test, **When** the test runs in French and in English, **Then** the asserted texts match the selected language.

---

### User Story 3 - Run GUI tests in CI headlessly (Priority: P2)

As a developer, I want the GUI test suite to run in the existing CI pipeline under a headless display, so that every push and pull request is verified against UI regressions automatically.

**Why this priority**: Local-only tests depend on developer discipline; CI integration makes the safety net systematic. It is separable from story 2 (tests can exist and run locally first).

**Independent Test**: Push a change and observe the CI pipeline execute the GUI test suite headlessly and report pass/fail alongside the existing unit and integration tests.

**Acceptance Scenarios**:

1. **Given** a push to the repository, **When** CI runs, **Then** the GUI test suite executes under a headless display and its result is reported.
2. **Given** a UI regression introduced by a change, **When** CI runs, **Then** the pipeline fails and identifies the failing GUI scenario.
3. **Given** the GUI test suite, **When** run locally on a developer machine with a display, **Then** it produces the same pass/fail result as in CI.

---

### User Story 4 - Keep GUI tests reliable and maintainable (Priority: P3)

As a developer, I want the GUI tests to be deterministic and robust against timing (animations, countdowns) and environment differences, so that failures indicate real regressions rather than flakiness.

**Why this priority**: Flaky tests erode trust and would lead to the suite being disabled — lower priority than having the tests exist and run in CI, but necessary for long-term value.

**Independent Test**: Run the GUI test suite repeatedly (e.g., 10 consecutive runs, locally and in CI) and observe a stable pass rate with no intermittent failures.

**Acceptance Scenarios**:

1. **Given** the GUI test suite, **When** executed 10 times consecutively in the same environment, **Then** all runs produce identical results.
2. **Given** a test waiting for a UI state (dialog appearance, countdown tick), **When** the state is slow to appear, **Then** the test waits with a bounded timeout and fails with a clear message rather than passing silently or hanging.
3. **Given** a failing GUI test, **When** it fails, **Then** the output identifies the scenario, the expected state, and the actual state observed.

---

### Edge Cases

- How do tests handle the attempt countdown/timer without waiting real minutes per test? (Tests must be able to control or accelerate time-dependent behavior.)
- What happens when a dialog or window fails to appear within the expected timeout?
- How are tests isolated from each other (settings persistence, dictionary state) so one test's actions don't affect the next?
- How does the suite behave on a machine without a display (CI) versus with one (local)?
- How are randomized elements (target word selection) made deterministic for tests?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The project constitution MUST be amended to lift the 2026-12-29 temporary exception deferring automated IHM tests, with the amendment documented (date, approval, migration plan) per the governance section.
- **FR-002**: An automated GUI test suite MUST exist that drives the application through its graphical interface without human interaction.
- **FR-003**: The suite MUST cover the home page: language selection, difficulty selection, and starting a game.
- **FR-004**: The suite MUST cover a complete game round: valid guesses, invalid guesses (wrong length, not in dictionary, invalid characters), discovered-letters updates, attempts counter, and message area.
- **FR-005**: The suite MUST cover the help feature (letter reveal) and the attempt timer behavior.
- **FR-006**: The suite MUST cover abandon and quit flows, including their confirmation dialogs, and MUST verify the target word is never revealed on abandon.
- **FR-007**: The suite MUST cover end-of-round dialogs for both win and loss, including target word and definition display and the available actions.
- **FR-008**: The suite MUST verify player-facing strings in both French and English.
- **FR-009**: The suite MUST be executable locally on a developer machine and headlessly in the existing CI pipeline, with results reported in both.
- **FR-010**: Tests MUST be deterministic: randomized elements (e.g., target word selection) and time-dependent behavior (e.g., countdown) MUST be controllable by the tests.
- **FR-011**: Tests MUST be isolated from each other; no test's side effects (settings, game state) may influence another test's outcome.
- **FR-012**: A failing test MUST produce output identifying the scenario, expected state, and actual state; waits on UI states MUST use bounded timeouts.
- **FR-013**: Game rules MUST remain independent of the GUI test harness, per constitution principle I (the harness drives the interface; it does not reimplement game logic).
- **FR-014**: The GUI test suite MUST be wired into the build so it can be executed through the project's standard test entry point alongside existing unit and integration tests.

### Key Entities

- **GUI Test Scenario**: A single automated journey through the interface (e.g., "win a round in French"), with a given state, actions, and expected observable outcomes.
- **Test Harness**: The component that launches the application, simulates user input, and observes displayed state on behalf of scenarios.
- **CI Pipeline**: The existing automated build/test execution that must additionally run the GUI suite headlessly.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of the player journeys listed in FR-003 through FR-008 are covered by at least one automated GUI test scenario.
- **SC-002**: The GUI test suite passes on 10 consecutive runs in the same environment with zero intermittent failures and zero failures caused by flakiness (timing, environment, or inter-test interference).
- **SC-003**: The CI pipeline runs the GUI test suite on every push and reports its result; a deliberately introduced UI regression is detected by the suite.
- **SC-004**: A developer can execute the full GUI test suite locally with a single standard command, with results available in under 5 minutes.
- **SC-005**: The amended constitution no longer contains the temporary IHM-test exception, and the amendment record (date, approval, migration plan) is present.

## Assumptions

- The application remains a GNOME/Vala desktop application playable exclusively through its graphical interface (constitution principles I, II, and technology constraints unchanged).
- The existing CI pipeline (feature 006) can be extended to provide a headless display for GUI tests.
- The existing unit and integration test suites remain in place and continue to pass; this feature adds GUI coverage rather than replacing existing tests.
- Documented manual validation scenarios from previous features may be retained as supplementary documentation but are no longer mandatory substitutes for automated coverage once the constitution is amended.
- The amendment to the constitution is approved by the user as part of this feature (confirmed 2026-12-30).
- Test determinism may require minor testability hooks in the application (e.g., injecting a fixed target word or clock); such hooks must not create a player-facing non-GUI interface (principle II).
