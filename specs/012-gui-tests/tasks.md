# Tasks: Automated GUI Tests

**Input**: Design documents from `/specs/012-gui-tests/` (plan.md, spec.md, research.md, data-model.md, contracts/gui-tests.md, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/ — all complete

**Tests**: This feature IS a test suite; constitution III (as amended by US1) mandates Test-First. Test tasks are written FIRST and must FAIL (RED) before implementation tasks make them pass (GREEN).

**Organization**: Tasks are grouped by user story (US1–US4 from spec.md) to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1–US4)
- Exact file paths in descriptions

## Path Conventions

- Single project: `src/`, `tests/` at repository root (Vala/meson, GTK4/libadwaita)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the GUI test suite location and wire it into the build.

- [X] T001 Create `tests/gui/` directory with a `tests/gui/meson.build` skeleton and add `subdir('gui')` to `tests/meson.build`; verify `meson setup build && meson compile -C build` still succeeds with an empty suite

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Refactors and seams that ALL GUI test stories depend on (research R-03, R-05; data-model.md → Testability Seams). Behavior-preserving: existing unit/integration suites must stay green throughout.

**⚠️ CRITICAL**: No user story test work (US2–US4) can begin until this phase is complete. US1 (constitution amendment) is independent of code but MUST complete before any US2–US4 task.

- [X] T002 Move `OxymotApplication` (and `APP_CSS`) verbatim from `src/ui/main.vala` to a new `src/ui/application.vala`; reduce `src/ui/main.vala` to only `int main()`; update `src/ui/meson.build` source list (research R-03)
- [X] T003 [P] Extract a `liboxymot-ui` static library in `src/ui/meson.build` from all UI sources except `main.vala` plus the gresource bundle; link the `oxymot` executable against it; verify build and `meson test -C build` pass unchanged (research R-03; data-model.md → Testability Seams "liboxymot-ui static library")
- [X] T004 [P] Extract the countdown tick logic in `src/ui/game-page.vala` into a single callable method (one-second advance + timeout transition at zero) that the production `GLib.Timeout.add(1000, …)` wiring calls; no behavior change; existing tests pass (research R-05; data-model.md → Testability Seams "Countdown tick method"; contracts/gui-tests.md §1)
- [X] T005 Create shared GUI test harness helpers in `tests/gui/helpers.vala`: GTK/Adw initialization, in-memory settings fixture (`GSETTINGS_BACKEND=memory` + `Settings.reset_all()`), `key-pressed` emission helper for `Gtk.EventControllerKey`, button-click helper, and a bounded main-loop pump with timeout that fails with scenario/expected/actual message (research R-06/R-07; data-model.md → TestHarness responsibilities; contracts/gui-tests.md §1, §2, §6)

**Checkpoint**: Foundation ready — `liboxymot-ui` links, tick seam callable, harness helpers compile. US2–US4 can now begin; US1 could already be done.

---

## Phase 3: User Story 1 — Amend the constitution to reintroduce automated IHM testing (Priority: P1)

**Goal**: Lift the 2026-12-29 temporary exception deferring automated IHM tests, with a documented amendment per the Governance section (research R-08).

**Independent Test**: Read `.specify/memory/constitution.md` and verify principle III no longer defers automated IHM tests, principle IV requires automated IHM coverage, and the amendment record (date, approval, migration plan) is present — quickstart.md V1.

### Implementation for User Story 1

- [X] T006 [US1] Amend principle III in `.specify/memory/constitution.md`: delete the "Temporary exception approved 2026-12-29" paragraph; state that automated IHM tests are required and follow the same Test-First discipline as other components (research R-08)
- [X] T007 [US1] Amend principle IV and the "Development Workflow and Migration" section in `.specify/memory/constitution.md`: automated GUI suite is the required IHM rendering/navigation coverage; documented manual validation scenarios become an optional supplement (research R-08)
- [X] T008 [US1] Add the amendment record to the **Amendment Log** section of `.specify/memory/constitution.md` (same location as the 2.1.0 record): date 2026-12-30, approval (project owner, explicit request + confirmed "Amend now" choice), migration plan (existing manual scenarios in previous specs' quickstart.md retained as supplementary; from this feature onward IHM changes require automated GUI coverage; the 012 suite is the initial required coverage); bump the constitution footer (new version number, `Last Amended: 2026-12-30`) (research R-08)

**Checkpoint**: Constitution amended and self-consistent; quickstart V1 passes. No code affected.

---

## Phase 4: User Story 2 — Automated tests of the full player journey (Priority: P1) 🎯 MVP (with US1)

**Goal**: A GUI test suite driving the complete player journey — home page, settings selection, full rounds (guesses, rejections, help, timer, abandon/quit confirmations), end-of-round dialogs, FR/EN strings — runnable locally via `meson test -C build` (spec FR-002…FR-008, FR-014; research R-09).

**Independent Test**: `meson test -C build` runs the five new `gui` executables and they pass; quickstart V2 and V4 pass.

### Tests for User Story 2 ⚠️ WRITE FIRST, ensure they FAIL before T015

- [X] T009 [P] [US2] Write `tests/gui/test_starting_page.vala` (RED): language/difficulty/word-length/help controls persist to Settings on change, Play and Quit signals emit, zone labels and logo render, FR/EN labels (spec FR-003, FR-008; contracts/gui-tests.md §2)
- [X] T010 [P] [US2] Write `tests/gui/test_game_page.vala` (RED): zone order (attempts/countdown, discovery row, definition, grid, message, buttons), letter input via emitted `key-pressed`, Enter/Backspace, rejected guesses show catalog messages without consuming attempts, row coloring CSS classes, discovery row updates, definition text, attempts label, countdown tick seam incl. 60-tick timeout (expired row styling, frozen partial input, next row active, last-attempt loss), help letter reveal, abandon button visibility (spec FR-004, FR-005, FR-010; data-model.md → State Transitions Covered by the Suite)
- [X] T011 [P] [US2] Write `tests/gui/test_dialogs.vala` (RED): ConfirmDialog and EndRoundDialog texts and button signals in FR and EN; end-of-round dialog reveals target word + definition on win and loss; abandon path never reveals the target (spec FR-006, FR-007, FR-008)
- [X] T012 [P] [US2] Write `tests/gui/test_app_flow.vala` (RED): OxymotApplication navigation — starting page → round → end-round dialog → play again / back to start; abandon confirm (returns to starting page) and cancel (round unchanged); mid-round window close intercepted by quit confirmation (confirm exits, cancel continues); quit from starting page immediate; set `OXYMOT_DEBUG_TARGET` per scenario and unset afterwards (spec FR-003…FR-007; data-model.md → Isolation Rules; contracts/gui-tests.md §3)
- [X] T013 [P] [US2] Write `tests/gui/test_i18n_ui.vala` (RED): cross-cutting FR/EN player-facing string assertions for all pages and dialogs (spec FR-008)

### Implementation for User Story 2

- [X] T014 [US2] Register the five test executables in `tests/gui/meson.build`: each links `liboxymot-ui` + core/dict/i18n deps + resources, uses `tests/gui/helpers.vala`, and sets `GSETTINGS_BACKEND=memory` in its `test()` environment (depends on T003, T005, T009–T013; data-model.md → UiTestSuite fields; contracts/gui-tests.md §4)
- [X] T015 [US2] Make all US2 suites pass (GREEN): fix test wiring and any UI defects the tests expose, without changing game rules (constitution I) or player-facing behavior except genuine bug fixes; verify the FULL `meson test -C build` (unit + integration + gui) is green and no log output contains target words, letters, or guesses (constitution V)

**Checkpoint**: US2 complete — full player journey covered by automated tests, locally runnable via the standard entry point. MVP (US1 + US2) is deliverable here.

---

## Phase 5: User Story 3 — Run GUI tests in CI headlessly (Priority: P2)

**Goal**: The GUI suite runs in the existing GitHub Actions pipeline under Xvfb, reporting through the same `meson test` result (spec FR-009; research R-02, R-10).

**Independent Test**: Push a branch and observe CI run the gui suites headlessly and pass; quickstart V3 and V7 pass.

### Implementation for User Story 3

- [X] T016 [US3] Update `.github/workflows/ci.yml`: add `xvfb` to the apt install step; change the test step to `xvfb-run -a meson test -C build --print-errorlogs` with step env `GDK_BACKEND: x11` and `WAYLAND_DISPLAY: ""` (research R-10; contracts/gui-tests.md §5)
- [X] T017 [US3] Apply the identical test-step change to `.github/workflows/release.yml` (research R-10)
- [ ] T018 [US3] Verify on a real push: CI runs the gui suites headlessly and passes; then introduce a deliberate UI regression (quickstart V6), confirm the pipeline fails naming the scenario, and revert (spec SC-003; quickstart V7)

**Checkpoint**: US3 complete — CI systematically catches UI regressions.

---

## Phase 6: User Story 4 — Keep GUI tests reliable and maintainable (Priority: P3)

**Goal**: Deterministic, non-flaky suite with clear failure output (spec FR-010…FR-012; SC-002).

**Independent Test**: 10 consecutive headless runs produce identical results; a forced failure names scenario, expected, and actual state — quickstart V5.

### Implementation for User Story 4

- [X] T019 [US4] Execute the 10-consecutive-run determinism check (quickstart V5) locally under `xvfb-run`; fix any flakiness found in `tests/gui/*` (bounded main-loop pumps per contracts/gui-tests.md §6, isolation per data-model.md → Isolation Rules, no wall-clock dependence); record the full-suite wall time and confirm it is under 5 minutes (spec SC-004)
- [X] T020 [US4] Verify every GUI test failure mode produces output identifying the scenario (GLib.Test path), expected state, and actual state (spec FR-012; contracts/gui-tests.md §6); improve assertion messages in `tests/gui/*` where missing

**Checkpoint**: US4 complete — suite is trustworthy enough to gate merges.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Versioning, documentation, and final end-to-end validation.

- [X] T021 Bump version from 1.6.0 to 1.7.0 in `meson.build` (MINOR per constitution VI; research R-11)
- [X] T022 [P] Document GUI test execution (local `meson test -C build` and headless `xvfb-run -a` variant) in `README.md`
- [X] T023 Run the full quickstart.md validation guide (V1–V8) and confirm every scenario passes
- [X] T024 [P] Final constitution V audit: grep test sources and a verbose test run log for any target word, letter, or guess material; confirm none present

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — starts immediately
- **Foundational (Phase 2)**: Depends on T001 — BLOCKS US2–US4 (US1 is independent)
- **US1 (Phase 3)**: Independent of code phases, but BLOCKS US2–US4: the active constitution (v2.1.0) defers automated IHM tests until the amendment lands, so no GUI test task (T009 onward) may start before T006–T008 are complete (plan.md Constitution Check: "story 1 amends the constitution first")
- **US2 (Phase 4)**: Depends on Foundational (T002–T005) AND on US1 (T006–T008)
- **US3 (Phase 5)**: Depends on US2 (needs a passing suite to run in CI)
- **US4 (Phase 6)**: Depends on US2 (needs the suite to exist); can run parallel with US3
- **Polish (Phase 7)**: Depends on all desired stories complete

### User Story Dependencies

- **US1 (P1)**: No dependencies on other stories or code; US2–US4 depend on it (constitution gate)
- **US2 (P1)**: Depends on Foundational only
- **US3 (P2)**: Depends on US2
- **US4 (P3)**: Depends on US2; independent of US3

### Within Each User Story

- US2 test tasks (T009–T013) MUST be written and FAIL before T015 makes them pass (constitution III Test-First)
- T014 (meson registration) requires T003, T005 and at least the test files it registers
- Commit after each task or logical group

### Parallel Opportunities

- T003 and T004 (different files: `src/ui/meson.build` vs `src/ui/game-page.vala`)
- T006–T008 are same-file (constitution.md) — sequential
- T009, T010, T011, T012, T013 (five different test files) — all parallel
- T016 and T017 (two different workflow files) — parallel
- US3 and US4 can proceed in parallel once US2 is done
- T022 and T024 (README vs test audit) — parallel

---

## Parallel Example: User Story 2

```bash
# Launch all five RED test tasks together (different files):
Task: "Write tests/gui/test_starting_page.vala (RED)"   # T009
Task: "Write tests/gui/test_game_page.vala (RED)"       # T010
Task: "Write tests/gui/test_dialogs.vala (RED)"         # T011
Task: "Write tests/gui/test_app_flow.vala (RED)"        # T012
Task: "Write tests/gui/test_i18n_ui.vala (RED)"         # T013
# Then sequentially: T014 (register in meson) → T015 (GREEN)
```

---

## Implementation Strategy

### MVP First (US1 + US2)

1. Complete Phase 1 (T001) and Phase 2 (T002–T005) — foundation ready
2. Complete Phase 3 (T006–T008) — constitution amended (independent, can be first)
3. Complete Phase 4 (T009–T015) — full GUI suite green locally
4. **STOP and VALIDATE**: run quickstart V1, V2, V4 — MVP delivered (constitution compliant + full player journey automatically tested locally)

### Incremental Delivery

1. Setup + Foundational → build refactor done, existing tests green
2. US1 → constitution amended (documentation increment)
3. US2 → local GUI suite (MVP!)
4. US3 → CI headless execution
5. US4 → determinism hardening
6. Polish → version bump, docs, full validation

### Parallel Team Strategy

With multiple developers:
1. Team completes Setup + Foundational together
2. Developer A: US1 (documentation only, anytime)
3. Once Foundational done — Developer B: US2 test files (T009–T013 in parallel pairs)
4. Once US2 done — Developer B: US3, Developer C: US4 (parallel)

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- US2 test tasks must FAIL before T015 (RED-GREEN, constitution III)
- The foundational refactor (T002–T004) is behavior-preserving: existing suites must stay green throughout
- No game rules may move into the UI or the test harness (constitution I; spec FR-013)
- No log output may contain target words, letters, or guesses (constitution V; T015, T024)
- Stop at any checkpoint to validate the story independently via quickstart.md
