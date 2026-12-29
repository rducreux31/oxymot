> **Historical notice — CLI withdrawn (2026-12-29):** CLI tasks below are withdrawn and must not be executed. Oxymot is IHM-only under constitution 2.0.0; only the historical non-CLI work remains relevant.

# Tasks: Quit Game Anytime & Abandon Current Round

**Input**: Design documents from `/specs/002-quit-abandon-game/`

**Prerequisites**: Feature 001 complete (T001–T040, `specs/001-oxymot-game/tasks.md`); plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/, quickstart.md

**Tests**: INCLUDED — constitution principle III (Test-First, NON-NEGOTIABLE) mandates TDD for logic-bearing tasks: test tasks are written FIRST and must FAIL before their implementation tasks begin (red-green-refactor). US1 adds no game logic (UI/navigation wiring only); per the convention established in feature 001 for UI tasks, it is validated by the GUI scenarios in `quickstart.md` plus the full regression suite.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

**Numbering**: Task IDs continue feature 001 (T001–T040) so code-comment references stay globally unique across the repository.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: Which user story this task belongs to (US1, US2)
- Exact file paths included in every task
- `data-model.md → Entity.field` citations point to the canonical constraint definitions; task-specific narrowings are called out explicitly

## Path Conventions

- **Single project**: `src/`, `tests/`, `data/`, `packaging/` at repository root (per plan.md structure)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Feature-level project initialization (the build system, libraries, and test harness from feature 001 are reused unchanged)

- [X] T041 Bump version 0.1.0 → 0.2.0 (MINOR, additive feature per research R-07 / constitution VI) in root `meson.build`, the `VERSION` constant in `src/cli/main.vala`, and `version:` in `packaging/snap/snapcraft.yaml` — keep all three in sync

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared UI infrastructure that BOTH user stories need

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T042 Create reusable `ConfirmDialog` in `src/ui/confirm-dialog.vala` per `contracts/ui.md` → ConfirmDialog: `Adw.AlertDialog` subclass with configurable heading/body, **Cancel** default response + destructive confirm response (`Adw.ResponseAppearance.DESTRUCTIVE`), `set_close_response("cancel")` (Escape/dialog-close = cancel), and a response signal distinguishing confirm/cancel; two variants are used later (quit mid-round, abandon) per research R-02. Register the new file in `src/ui/meson.build`

**Checkpoint**: Foundation ready — the shared confirmation component exists; user story implementation can now begin.

---

## Phase 3: User Story 1 — Quit the game from any screen (Priority: P1) 🎯 MVP

**Goal**: A visible Quit control on every screen (starting page, game page, end-of-round dialog); the window close button is an equivalent path; quitting mid-round asks for confirmation (cancel changes nothing); quitting from the starting page or the end-of-round dialog is immediate; every exit emits the structured `app_quit` log.

**Independent Test**: GUI scenarios G-14, G-15, G-16, G-17, G-21 (quit part), G-23 from `quickstart.md` pass; `meson test -C build` fully green (feature 001 regression); `app_quit` events visible in logs with correct `ROUND_ACTIVE`.

*No automated test tasks in this phase: US1 adds no game logic (UI/navigation wiring only) — validated by GUI scenarios + regression suite, per feature 001 convention for UI tasks.*

### Implementation for User Story 1

- [X] T043 [P] [US1] Add a **Quit** button to `src/ui/starting-page.vala`, visible next to Play, emitting a `quit_requested` signal; no confirmation on this screen (FR-001, FR-010; `contracts/ui.md` → StartingPage)
- [X] T044 [P] [US1] Add a button row under the grid in `src/ui/game-page.vala` with a **Quit** button emitting `quit_requested` (FR-002; `contracts/ui.md` → GamePage). The row is extended with the Abandon button in US2 (T053)
- [X] T045 [P] [US1] Add a **Quit** response to `src/ui/end-round-dialog.vala` alongside Play again / Back to start; immediate exit, no confirmation (FR-003; `contracts/ui.md` → EndRoundDialog)
- [X] T046 [US1] Wire quit orchestration in `src/ui/main.vala`: keep a `current_round` reference (set in `start_round`, cleared when leaving the game page); connect every `quit_requested` → `window.close()`; intercept the window `close-request` signal — if `current_round` is IN_PROGRESS, present the quit-variant `ConfirmDialog` (T042) and stop the close until confirmed (cancel → round continues unchanged); on every close path emit the new structured `log_app_quit(round_active)` helper added to `src/core/logging.vala` (field `ROUND_ACTIVE`) (FR-004, FR-005, FR-010; research R-01/R-06; `contracts/ui.md` → Window close; data-model.md → Observability) (depends on T042, T043, T044, T045)
- [ ] T047 [US1] Validate US1: run `meson test -C build` (feature 001 regression green) and GUI scenarios G-14…G-17, G-21 (quit part), G-23 per `quickstart.md`; verify `app_quit` structured logs show `ROUND_ACTIVE` true mid-round and false otherwise (depends on T046)

**Checkpoint**: User Story 1 fully functional and testable independently — the app can be quit from every screen with the confirmed mid-round guard. This is the MVP.

---

## Phase 4: User Story 2 — Abandon the current round (Priority: P2)

**Goal**: An Abandon control on the game page while a round is IN_PROGRESS; confirmation required; the round ends as ABANDONED (neither win nor loss, target word kept hidden, attempts/guesses preserved); the player returns to the starting page and can start a fresh round; the round lifecycle including abandon is exercisable headlessly via `oxymot-cli round`.

**Independent Test**: Unit + integration tests T048–T050 green; CLI scenarios SC-G…SC-K pass; GUI scenarios G-18…G-22 pass; US1 and feature 001 suites still green.

### Tests for User Story 2 ⚠️ (write FIRST, ensure they FAIL)

- [X] T048 [P] [US2] Write FAILING unit tests in `tests/unit/core/test_round.vala` for `Round.abandon()`: IN_PROGRESS → ABANDONED transition; `attempts_used` and `guesses` unchanged; `abandon()` from WON/LOST/ABANDONED returns false with no state change; `submit_guess` after abandon rejected with `ROUND_ENDED` and no attempt consumed; no new API exposes the target word. Canonical constraints: data-model.md → `RoundStatus` (ABANDONED), `Round.abandon()`, `Round.attempts_used`, `Round.guesses`, state transitions table (FR-007, FR-009, FR-011)
- [X] T049 [P] [US2] Write FAILING contract tests in `tests/integration/test_cli.vala` for the `oxymot-cli round` command exactly per `contracts/cli.md`: exit codes 0/1/4/5; text + JSON output schemas; `status` values including `ABANDONED`; rejection reasons (`wrong_length`, `not_in_dictionary`, `invalid_characters`, `round_ended`); abandon guard after round end (`round_not_in_progress`); target word never present in stdout/stderr. Covers `quickstart.md` SC-G…SC-K
- [X] T050 [P] [US2] Write FAILING headless integration tests in `tests/integration/test_game_flow.vala` for the abandon flow (US-2.1…US-2.3 headless): abandon mid-round → status ABANDONED with attempts preserved; abandon with zero guesses; `new_round` after abandon → fresh IN_PROGRESS round with a new target; submit after abandon rejected. Canonical constraint: data-model.md → Round state transitions table

### Implementation for User Story 2

- [X] T051 [US2] Implement `RoundStatus.ABANDONED` + `Round.abandon()` in `src/core/round.vala` making T048 and T050 pass: guard — only from IN_PROGRESS, otherwise no-op returning false; effect — status = ABANDONED, `attempts_used`/`guesses` untouched, structured `log_round_end("ABANDONED", attempts_used)` emitted; target word not exposed (FR-007, FR-009, FR-011; data-model.md → `Round.abandon()`, `RoundStatus`) (depends on T048)
- [X] T052 [US2] Implement the `round` command in `src/cli/main.vala` making T049 pass: `--lang`, `--length`, repeatable `--guess`, `--abandon`, `--format text|json` exactly per `contracts/cli.md`; forward to `liboxymot-core`/`liboxymot-dict` only — no game rules in the CLI layer (constitution II); never print the target word (depends on T051)
- [X] T053 [US2] Add an **Abandon** button to the GamePage button row in `src/ui/game-page.vala` (created in T044), visible only while the round is IN_PROGRESS, emitting `abandon_requested` (FR-006, FR-009; `contracts/ui.md` → GamePage) (depends on T044)
- [X] T054 [US2] Wire abandon orchestration in `src/ui/main.vala`: on `abandon_requested` → present the abandon-variant `ConfirmDialog` (T042); on confirm → `current_round.abandon()` (T051) then `show_starting_page()`; on cancel → nothing changes (FR-007, FR-008, FR-010; `contracts/ui.md` → navigation flow) (depends on T042, T051, T053)
- [ ] T055 [US2] Validate US2: `meson test -C build` green (T048–T050 + all regressions); CLI scenarios SC-G…SC-K; GUI scenarios G-18…G-22 per `quickstart.md` (depends on T052, T054)

**Checkpoint**: User Stories 1 AND 2 both work independently — quit from anywhere, abandon mid-round with confirmation, target word never revealed on abandon.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, packaging, and final delivery requirements

- [X] T056 [P] Update `README.md`: document the Quit/Abandon controls and confirmation behavior, the new `oxymot-cli round` command with examples, and version 0.2.0
- [ ] T057 [P] Rebuild and validate packaging at 0.2.0 per `quickstart.md` → Packaging validation: Flatpak (`packaging/flatpak/org.oxymot.json`) and Snap (`packaging/snap/snapcraft.yaml`); run G-14…G-23 plus smoke subset G-3/G-8/G-9 inside both sandboxes
- [ ] T058 Run full `quickstart.md` validation: SC-G…SC-K, G-14…G-23 on desktop; verify spec success criteria SC-001…SC-004 (depends on all previous tasks)
- [X] T059 [P] Final constitution-I review: confirm the abandon transition lives only in `liboxymot-core` and `src/ui/` + `src/cli/` remain thin forwarders; confirm the privacy rule (target word never logged or printed, including on abandon); update code comments with task IDs (T041–T059)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories (both stories use `ConfirmDialog`)
- **User Story 1 (Phase 3)**: Depends on Foundational
- **User Story 2 (Phase 4)**: UI tasks depend on US1 — they share `src/ui/main.vala` (orchestration pattern from T046) and the GamePage button row (T044); sequential file-level dependency, same convention as feature 001 US2/US3. US2 core/CLI tasks (T048–T052) depend only on Foundational
- **Polish (Phase 5)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Starts after Foundational — no dependency on other stories. Delivers the MVP (quit from anywhere).
- **User Story 2 (P2)**: Test tasks (T048–T050) and core/CLI implementation (T051–T052) can start right after Foundational, in parallel with US1 (disjoint files); UI tasks T053–T054 wait for US1's T044/T046 (shared files). Independently testable via T048–T050 + SC-G…SC-K.

### Within Each User Story

- Tests MUST be written and FAIL before implementation (constitution III)
- Core library before CLI; CLI/core before UI orchestration
- Story complete (checkpoint green) before moving to next priority

### Parallel Opportunities

- Phase 3: T043 ∥ T044 ∥ T045 (different files)
- Phase 4: T048 ∥ T049 ∥ T050 (test tasks, different files); T052 ∥ T053 (after T051 and T044 respectively)
- Cross-story: T048–T052 (core + CLI) can proceed in parallel with Phase 3 UI work — disjoint files
- Phase 5: T056 ∥ T057 ∥ T059

---

## Parallel Example: User Story 1

```bash
# Launch all US1 button tasks together (different files):
Task: "T043 [US1] Quit button in src/ui/starting-page.vala"
Task: "T044 [US1] Button row + Quit button in src/ui/game-page.vala"
Task: "T045 [US1] Quit response in src/ui/end-round-dialog.vala"

# Then, in dependency order:
# T046 (orchestration in src/ui/main.vala + log_app_quit in src/core/logging.vala) → T047 (validation)
```

---

## Parallel Example: User Story 2

```bash
# Launch all US2 test tasks together (different files, all must FAIL first):
Task: "T048 [US2] Write FAILING unit tests tests/unit/core/test_round.vala (abandon)"
Task: "T049 [US2] Write FAILING contract tests tests/integration/test_cli.vala (round command)"
Task: "T050 [US2] Write FAILING integration tests tests/integration/test_game_flow.vala (abandon flow)"

# Then, in dependency order:
# T051 (core abandon) → T052 (CLI round) ∥ T053 (Abandon button, after T044) → T054 (orchestration) → T055 (validation)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T041)
2. Complete Phase 2: Foundational (T042) — CRITICAL, blocks both stories
3. Complete Phase 3: User Story 1 (T043–T047)
4. **STOP and VALIDATE**: G-14…G-17, G-21 (quit part), G-23 pass; `meson test -C build` green
5. Deploy/demo if ready — the game can now be quit from any screen with a mid-round guard

### Incremental Delivery

1. Setup + Foundational → foundation ready
2. + US1 → test independently → demo (MVP: quit anywhere)
3. + US2 → test independently → demo (abandon round)
4. + Polish → docs, packaging at 0.2.0, full quickstart validation

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together (T041–T042)
2. Developer A: US1 UI (T043–T047); Developer B: US2 core + CLI (T048–T052) — disjoint files
3. US2 UI (T053–T054) after US1's shared-file tasks land; single developer otherwise
4. Polish tasks (T056, T057, T059) fully parallelizable

---

## Notes

- [P] tasks = different files, no dependencies on incomplete tasks
- [USx] label maps task to user story for traceability
- Test tasks must FAIL before their implementation tasks start (constitution III — red-green-refactor)
- `data-model.md → Entity.field` citations are the canonical constraint source; do not duplicate constraint prose
- Task IDs continue feature 001 (T041+) for globally unique code-comment references
- Version bump (T041) must keep `meson.build`, `src/cli/main.vala`, and `packaging/snap/snapcraft.yaml` in sync (constitution VI)
- Privacy rule: the target word is never logged or printed — including on abandon (FR-011)
- Commit after each task or logical group
- Stop at any checkpoint to validate the story independently
