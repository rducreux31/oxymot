# Tasks: Persistent Discovered-Letters Row

**Input**: Design documents in `specs/004-discovered-letters-row/`
**Prerequisites**: constitution 2.0.0; spec.md; plan.md; research.md; data-model.md; contracts/ui.md; quickstart.md

**Organization**: T073–T074 are RED tests (constitution III: tests written → user approved → tests fail → then implement). T075–T076 implement User Story 1 (core rule + row). T077 and T078 verify User Stories 2 and 3. T079 updates documentation and version. T080–T081 validate. Feature 001 tasks are T001–T040; feature 002 tasks are T041–T059; feature 003 tasks are T060–T072; this feature continues at T073. Tests are included because the constitution (principle III) and plan.md mandate test-first for game logic; no automated IHM test task is added under the temporary exception.

**Format**: `[ID] [P?] [Story] Description` — **[P]**: parallelizable (different files, no dependencies); **[Story]**: user story label (US1/US2/US3 from spec.md).

## Phase 1: RED automated tests (no automated IHM tests)

**Purpose**: Prove the new core behavior fails before implementation.

- [X] T073 [P] Add deterministic discovery unit tests in `tests/unit/core/test_discovery.vala` and register the suite in `tests/unit/core/meson.build`; cover `data-model.md` `Round.is_discovered`: fresh round discovers nothing; green positions become discovered after accepted guesses; orange/red evaluations never discover; accumulation and persistence across later guesses; rejected guesses (wrong length, not in dictionary, invalid characters) leave the set unchanged; duplicate letters discover only the exact green position; `Round.help_position` is unioned into the set; a winning guess discovers all positions; out-of-range positions return false; `Round.correctly_placed_count()` equals the number of discovered positions; calling `Round.is_discovered` and `Round.correctly_placed_count()` any number of times leaves `Round.attempts_used`, `Round.status`, `Round.help_position`, and `Round.guesses` unchanged (spec FR-009: discovery queries have no side effects).
- [X] T074 [P] Add real-dictionary integration coverage in `tests/integration/test_discovery_flow.vala` and register it in `tests/integration/meson.build`; play full rounds through the public `Round` API and, after each accepted guess, assert `data-model.md` `Round.is_discovered` matches an independently computed union of green positions plus `Round.help_position`.

**Approval gate (constitution III)**: the user must review and explicitly approve the tests written in T073/T074 before the RED check below is recorded and before any implementation task (T075 onward) begins. Phase 2 must not start without this approval.

**Independent RED check**: reconfigure/compile and record the expected failure caused by the missing `Round.is_discovered` API before writing implementation code.

## Phase 2: User Story 1 — discovered letters accumulate (P1) 🎯 MVP

**Story goal**: an always-visible row above the grid shows each correctly placed letter as soon as it is found and keeps it until round end.

**Independent test criteria**: T073 and T074 pass; manual IHM scenarios 1–5 of `quickstart.md` (tracked in T081).

- [X] T075 [US1] Implement `data-model.md` `Round.is_discovered` in `src/core/round.vala` (green in at least one accepted guess OR `Round.help_position` union; out-of-range → false; no new stored field; monotonic within a round) and refactor `Round.correctly_placed_count()` to count discovered positions, preserving spec-003 thresholds, leftmost help eligibility (guess-based), and help behavior.
- [X] T076 [US1] Convert the feature-003 hint row into the always-visible discovery row in `src/ui/game-page.vala`: rename `help_grid`/`help_cells`/`update_help_row()` to discovery naming; satisfy `data-model.md` discovery-row `Cell count` (exactly `word_length`, aligned with grid columns), `Visibility` (visible from construction, empty cells, never hidden), `Cell content` (target letter when `Round.is_discovered(col)`, empty otherwise), `Cell style` (existing `correct` class, uniform for player-found and help letters), and `Editability` (cells remain non-focusable `Gtk.Label`s; read-only holds by construction, no new guard code — verified end-to-end in T078); refresh every cell at construction and after each accepted guess; remove the legacy help-only visibility logic.

**Checkpoint**: User Story 1 is fully functional — T073/T074 green, row fills cumulatively after accepted guesses and never loses a letter.

## Phase 3: User Story 2 — hint letter shares the same row (P1)

**Story goal**: the feature-003 help letter appears in the same always-visible discovery row; no separate hint row exists.

**Independent test criteria**: help-union vectors of T073/T074 pass; manual IHM scenario 6 of `quickstart.md` (tracked in T081). Note: because `data-model.md` `Round.is_discovered` unions `Round.help_position`, the unified refresh of T076 already delivers this story's display behavior; this phase verifies it end-to-end.

- [X] T077 [US2] Verify US2 end-to-end: help-union vectors of T073/T074 pass; the help letter renders in the same discovery row through the unified refresh and no separate hint-row code path remains in `src/ui/game-page.vala`; all pre-existing suites (notably `test_help` and `test_help_flow`) stay green. Adjust code only if verification finds a gap.

**Checkpoint**: User Stories 1 AND 2 both work; the screen shows exactly one row above the grid.

## Phase 4: User Story 3 — the row is read-only (P2)

**Story goal**: the discovery row never accepts keyboard input or editing; input goes exclusively to the current guess row.

**Independent test criteria**: manual IHM scenario 5 of `quickstart.md` (tracked in T081); code inspection in T078.

- [X] T078 [US3] Verify `data-model.md` discovery-row `Editability` in `src/ui/game-page.vala`: discovery cells remain non-focusable `Gtk.Label`s, the page-level key controller is unchanged, and keyboard input (A–Z, Enter, Backspace) affects only the current guess row. No new guard code unless verification finds a gap (constitution VII).

**Checkpoint**: all user stories are independently functional.

## Phase 5: Documentation and version

- [X] T079 Bump the application version 1.0.0 → 1.1.0 (MINOR, additive per constitution VI) in `meson.build`, `packaging/snap/snapcraft.yaml`, and `README.md`; update the README feature list so the help bullet describes the always-visible read-only discovery row (discovered letters and help letter in the same row) and reference `specs/004-discovered-letters-row/` alongside the existing feature directories.

## Phase 6: Validation and final review

- [X] T080 Reconfigure, compile, and run all headless tests with `meson test -C build --print-errorlogs` (new suites plus all pre-existing suites as regression); run `glib-compile-schemas --strict --dry-run data`; record results and explicitly note any validation not performed.
- [X] T081 Perform the manual IHM validation scenarios in `specs/004-discovered-letters-row/quickstart.md` (row visible from start with empty cells; cumulative fill after accepted guesses; persistence; rejected-guess neutrality; attempts-indicator neutrality (FR-009); read-only input check; help letter in the same row with no separate hint row; win/loss/abandon behavior) when a graphical display is available, and record results only with evidence. This task satisfies the constitution principle III manual-validation MUST and spec SC-004/SC-005; do not mark it complete until actually performed or explicitly deferred by user decision.

## Dependencies and execution order

```text
T073 + T074 (RED, parallel) → T075 → T076 → T077 → T078 → T080 → T081
                                (T079 docs/version: independent files,
                                 may run in parallel after T076)
```

T073 and T074 may be written in parallel (different files). T075 supplies the `Round.is_discovered` API required by T076, so they are sequential despite touching different files. T077 and T078 are verification tasks on `src/ui/game-page.vala` and run sequentially after T076. T079 touches only documentation/packaging files and may proceed in parallel with T077/T078. T080 requires T075–T078 complete. T081 remains open until manual IHM validation is actually performed or explicitly deferred by user decision. No task adds a CLI or automated IHM test.

## Parallel examples

```text
# RED tests (independent files):
Task: "T073 [P] unit tests in tests/unit/core/test_discovery.vala + tests/unit/core/meson.build"
Task: "T074 [P] integration tests in tests/integration/test_discovery_flow.vala + tests/integration/meson.build"

# After T076, verification and docs can run in parallel (different files):
Task: "T077 [US2] verify help-letter unified display (src/ui/game-page.vala + test runs)"
Task: "T079 bump version/docs (meson.build, packaging/snap/snapcraft.yaml, README.md)"
```

## Implementation strategy

### MVP First (User Story 1)

1. Complete Phase 1: write T073/T074 and observe RED (missing `Round.is_discovered`).
2. Complete T075 (core rule) then T076 (row) → run T073/T074 green.
3. **STOP and VALIDATE**: User Story 1 independently testable — the row accumulates discovered letters.

### Incremental Delivery

1. RED tests → foundation proven failing.
2. US1 (T075–T076) → test independently (MVP).
3. US2 (T077) → verify help letter shares the row → test independently.
4. US3 (T078) → verify read-only → test independently.
5. T079–T080 → docs, version, full regression; T081 manual IHM when a display is available.

### Notes

- [P] tasks = different files, no dependencies.
- [Story] labels map tasks to spec.md user stories for traceability.
- Verify tests fail before implementing (constitution III).
- Commit after each task or logical group.
- Manual IHM validation must never be reported as performed without evidence.
