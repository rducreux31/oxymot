---

description: "Task list for feature 011: default difficulty selected at startup"
---

# Tasks: Default Difficulty Selected at Startup

**Input**: Design documents from `/specs/011-default-difficulty-selection/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/ui.md, quickstart.md

**Tests**: REQUIRED by the project constitution (principle III, Test-First) for
all non-IHM components. The new `Oxymot.Dict` helpers are non-IHM → TDD
red-green mandatory. IHM wiring is covered by manual validation scenarios
(constitution III temporary exception, 2026-12-29).

**Organization**: Tasks are grouped by user story to enable independent
implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2)
- Include exact file paths in descriptions

## Path Conventions

- **Single project**: `src/`, `tests/` at repository root (`/home/rducreux/Projects/oxymot`)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Confirm the baseline builds and existing tests pass before any change.

- [x] T001 Run baseline build and full test suite (`meson setup builddir` if needed, `meson compile -C builddir`, `meson test -C builddir`) and record that all pre-existing tests pass

**Checkpoint**: Baseline green — implementation can begin.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: GTK-free index-mapping helpers in `Oxymot.Dict`, needed by BOTH
user stories. TDD red-green per constitution III.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

### Tests for Foundational ⚠️ Write FIRST, ensure they FAIL before implementation

- [x] T002 [P] Write failing unit tests for `difficulty_to_index`, `difficulty_from_index`, and `resolve_selected_index` in `tests/unit/dict/test_difficulty.vala` — cite `data-model.md` → "Dropdown index mapping" validation rules: round-trip for EASY/MEDIUM/HARD (indices 0/1/2); `difficulty_from_index` throws `DifficultyError.UNKNOWN_VALUE` for `3` and `uint.MAX`; `resolve_selected_index(current, stored)` returns `current` when `current < 3`, else `difficulty_to_index(stored)` (notably when `current == uint.MAX`). Run `meson test -C builddir` and confirm the new tests FAIL (helpers do not exist yet)

**Gate**: User reviews and approves the failing tests (T002 output) before T003 implementation begins (constitution III).

### Implementation for Foundational

- [x] T003 Implement `difficulty_to_index(DifficultyLevel) → uint`, `difficulty_from_index(uint) → DifficultyLevel` (throws `DifficultyError.UNKNOWN_VALUE` on invalid index), and `resolve_selected_index(uint current, DifficultyLevel stored) → uint` in `src/dict/difficulty.vala`, as static functions in `Oxymot.Dict`, GTK-free, per `contracts/ui.md` §Library contract and `data-model.md` → "Dropdown index mapping". Run `meson test -C builddir` and confirm T002 tests now PASS (green)

- [x] T003b [P] Add a characterization unit test in `tests/unit/core/test_settings.vala` covering the defensive fallback in `Settings.difficulty`: when the stored string is unknown (written via the dconf/keyfile backend, bypassing schema `<choices>`), the getter returns `DifficultyLevel.MEDIUM` (canonical: `data-model.md` → "Difficulty preference"; defensive catch in `src/core/settings.vala`). Run `meson test -C builddir` and confirm it passes against existing behavior (no implementation change expected)

**Checkpoint**: Foundation ready — helpers tested, user story implementation can begin.

---

## Phase 3: User Story 1 — A difficulty level is pre-selected when the application starts (Priority: P1) 🎯 MVP

**Goal**: At application startup the difficulty selector always shows exactly one
selected level (persisted difficulty, default Medium) — never "None" — and a round
started immediately uses the displayed difficulty (spec FR-001…FR-005).

**Independent Test**: Launch with a fresh profile → selector shows Medium;
select Hard, quit, relaunch → selector shows Hard; start a round without
touching the selector → round uses the displayed difficulty. (quickstart.md
§Manual IHM validation scenarios 1–3.)

### Implementation for User Story 1

- [x] T004 [US1] Fix the difficulty dropdown construction in `src/ui/starting-page.vala`: build the localized `Gtk.StringList` model and `Gtk.PropertyExpression` from the current language's catalog strings (`Catalog.get_string(lang, StringId.DIFFICULTY_EASY/MEDIUM/HARD)`) and pass them to `new Gtk.DropDown(diff_model, diff_expr)` (replacing `new Gtk.DropDown(null, null)`); set `difficulty_dropdown.selected = Oxymot.Dict.difficulty_to_index(settings.difficulty)` BEFORE connecting `notify["selected"]`; rewrite the notify handler to use `Oxymot.Dict.difficulty_from_index(difficulty_dropdown.selected)` with a defensive catch that ignores invalid indices. The handler MUST still persist the new selection: `settings.difficulty = Oxymot.Dict.difficulty_from_index(difficulty_dropdown.selected)` (FR-007; `contracts/ui.md` §Starting page). Root cause and pattern: `research.md` R-01/R-02. Note: `retranslate()` is called at the end of the constructor and currently re-applies the (now valid) selection — verify it no longer clobbers the initial selection; the full `retranslate()` fix is T006
- [x] T005 [US1] Execute and record manual IHM validation scenarios 1–3 from `specs/011-default-difficulty-selection/quickstart.md` (fresh profile → Medium shown; immediate play uses Medium tier; Hard persists across relaunch). Record results in the feature directory (e.g. `specs/011-default-difficulty-selection/validation-US1.md`)

**Checkpoint**: User Story 1 fully functional — startup always shows a valid
pre-selected difficulty; MVP deliverable.

---

## Phase 4: User Story 2 — The displayed difficulty always matches the applied difficulty (Priority: P2)

**Goal**: The selector display and the difficulty applied to the next round never
diverge, including across live retranslation and invalid-state recovery
(spec FR-004, FR-006, FR-007).

**Independent Test**: For each level, set the selector, start a round, verify the
target word's tier matches; switch language repeatedly on the starting page and
verify a valid selection is always shown; corrupt the stored preference and
verify fallback to Medium. (quickstart.md §Manual IHM validation scenarios 4–6.)

### Implementation for User Story 2

- [x] T006 [US2] Update `retranslate()` in `src/ui/starting-page.vala`: replace the verbatim propagation `uint current_selection = difficulty_dropdown.selected; … difficulty_dropdown.selected = current_selection;` with `difficulty_dropdown.selected = Oxymot.Dict.resolve_selected_index(difficulty_dropdown.selected, settings.difficulty);` after installing the rebuilt model (research R-03; contracts/ui.md §Starting page). Depends on T003 (helpers) and T004 (constructor fix)
- [x] T007 [US2] Execute and record manual IHM validation scenarios 4–6 from `specs/011-default-difficulty-selection/quickstart.md` (display/round consistency for all three tiers; live retranslation keeps a valid selection; corrupted preference falls back to Medium). Record results in `specs/011-default-difficulty-selection/validation-US2.md`

**Checkpoint**: User Stories 1 AND 2 both work independently — display and
applied difficulty are consistent in all flows.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Final verification and documentation.

- [x] T008 Run the full automated suite (`meson test -C builddir`) and the automated section of `specs/011-default-difficulty-selection/quickstart.md`; confirm all unit and integration tests pass, including pre-existing `tests/unit/core/test_settings.vala`, `tests/integration/test_difficulty_flow.vala`, and `tests/integration/test_settings_lock.vala`
- [x] T009 [P] Update `specs/011-default-difficulty-selection/checklists/requirements.md` notes with the manual validation results references (T005, T007) and mark the feature spec `specs/011-default-difficulty-selection/spec.md` status from Draft to Ready

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — starts immediately
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories
  (T003 depends on T002; TDD red-green)
- **User Story 1 (Phase 3)**: Depends on Foundational (T004 needs the helpers
  from T003)
- **User Story 2 (Phase 4)**: Depends on US1 (T006 builds on T004's constructor
  fix) and Foundational
- **Polish (Phase 5)**: Depends on all user stories complete

### User Story Dependencies

- **US1 (P1)**: Starts after Phase 2 — no dependency on other stories
- **US2 (P2)**: Starts after US1 — integrates with US1's constructor fix but is
  independently testable via scenarios 4–6

### Within Each Phase

- Tests MUST be written and FAIL before implementation (T002 → T003), with user review/approval of the failing tests between T002 and T003 per constitution principle III ("tests written → user approved → tests fail → then implement")
- Helpers (T003) before UI wiring (T004, T006)
- Story complete (implementation + manual validation recorded) before moving to
  the next priority

### Parallel Opportunities

- T002 is the only test task; it must complete (red) before T003
- T005 and T007 (manual validation) can be executed while later implementation
  tasks proceed, but each validates its own story's checkpoint
- T008 and T009 can run in parallel (different artifacts)

---

## Parallel Example: Foundational + US1

```bash
# Step 1 — write failing tests (red):
Task: "T002 Write failing unit tests … in tests/unit/dict/test_difficulty.vala"

# Step 2 — implement helpers (green):
Task: "T003 Implement … in src/dict/difficulty.vala"

# Step 3 — UI fix, then manual validation:
Task: "T004 Fix the difficulty dropdown construction in src/ui/starting-page.vala"
Task: "T005 Execute and record manual IHM validation scenarios 1–3"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (baseline green)
2. Complete Phase 2: Foundational (T002 red → T003 green) — CRITICAL, blocks all stories
3. Complete Phase 3: User Story 1 (T004 + T005)
4. **STOP and VALIDATE**: fresh launch shows Medium, never "None"
5. Deploy/demo if ready — this alone fixes the reported bug

### Incremental Delivery

1. Setup + Foundational → helpers tested
2. Add US1 → validate independently → MVP (bug fixed)
3. Add US2 → validate independently → display/round consistency guaranteed
4. Polish → full suite green, docs updated

### Parallel Team Strategy

Small fix — single developer recommended. T002/T003 (library) and the manual
validation scenario preparation could be split, but the UI tasks T004/T006 touch
the same file and must be sequential.

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- T002/T003 follow strict TDD red-green (constitution III): verify the new
  tests FAIL before implementing the helpers
- IHM rendering/navigation is validated MANUALLY (constitution III temporary
  exception, 2026-12-29); record results, do not claim unexecuted scenarios
- Commit after each task or logical group
- Avoid: editing `src/ui/starting-page.vala` in parallel tasks (T004 and T006
  are sequential), vague tasks, cross-story dependencies that break independence
