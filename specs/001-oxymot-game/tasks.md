> **Historical notice — CLI withdrawn (2026-12-29):** CLI tasks below are withdrawn and must not be executed. Oxymot is IHM-only under constitution 2.0.0; only the historical non-CLI work remains relevant.

# Tasks: Multilingual Oxymot Game

**Input**: Design documents from `/specs/001-oxymot-game/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/, quickstart.md

**Tests**: INCLUDED — constitution principle III (Test-First, NON-NEGOTIABLE) mandates TDD. Test tasks are written FIRST and must FAIL before their implementation tasks begin (red-green-refactor).

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)
- Exact file paths included in every task
- `data-model.md → Entity.field` citations point to the canonical constraint definitions; task-specific narrowings are called out explicitly

## Path Conventions

- **Single project**: `src/`, `tests/`, `data/` at repository root (per plan.md structure)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [X] T001 Create project structure per plan.md: root `meson.build`, `src/core/`, `src/dict/`, `src/cli/`, `src/ui/` (each with `meson.build`), `data/dictionaries/`, `tests/unit/core/`, `tests/unit/dict/`, `tests/integration/`, `packaging/snap/`, `packaging/flatpak/`
- [X] T002 Configure root `meson.build`: `project('oxymot', ['vala', 'c'])`, version `'0.1.0'` (MAJOR.MINOR.BUILD per constitution VI), meson >= 0.59, GLib/Gio dependencies, `subdir()` includes; `gtk4` + `libadwaita-1` dependencies declared ONLY in `src/ui/meson.build` (core libraries stay GTK-free, constitution I)
- [X] T003 [P] Wire GLib.Test into the build: `tests/meson.build` + per-suite `meson.build` files so `meson test -C build` discovers and runs all suites (constitution III)
- [X] T004 [P] Create `data/meson.build` + `data/oxymot.gresource.xml` skeleton with `/org/oxymot/` resource prefix using `gnome.compile_resources`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T005 Prepare dictionaries per `contracts/dictionary-format.md` v1: write maintainer script `scripts/prepare-dictionaries` (filter alphabetic → NFD-normalize + uppercase → keep length 7–10 → dedupe → sort); generate `data/dictionaries/fr.txt` (Dicollecte, MPL 2.0) and `data/dictionaries/en.txt` (dwyl/english-words, Unlicense) per research R-01/R-02; write `data/dictionaries/NOTICE.md` with attribution; register both files in `data/oxymot.gresource.xml` under `/org/oxymot/dictionaries/`; verify contract integration targets (header `# oxymot-dictionary-format: 1`, every line `^[A-Z]{7,10}$`, sorted, unique, non-empty list for each length 7–10). Canonical constraints: data-model.md → `Dictionary.format_version`, `Dictionary.words_by_length`
- [X] T006 [P] Write FAILING unit tests `tests/unit/dict/test_normalize.vala` for accent normalization: é/è/ê→E, à→A, ç→C, mixed case → uppercase, already-normalized input unchanged (FR-013). Canonical constraint: data-model.md → `Word.letters`
- [X] T007 Implement accent normalization in `src/dict/normalize.vala` making T006 pass (NFD via `string.normalize` + filter `Char.iscombining` + uppercase, research R-04) (depends on T006)
- [X] T008 [P] Write FAILING unit tests `tests/unit/dict/test_language.vala` for the Language enum and OS-locale default: `fr*`→FR, `en*`→EN, any other locale→EN (FR-007 English fallback). Canonical constraint: data-model.md → `Language`
- [X] T009 Implement Language enum + locale mapping in `src/dict/language.vala` making T008 pass (depends on T008)
- [X] T010 [P] Write FAILING unit tests `tests/unit/core/test_word.vala` for the Word entity: letters normalized A–Z, length derived from letters, game-level length check 7–10. Canonical constraints: data-model.md → `Word.letters`, `Word.length`
- [X] T011 Implement Word entity in `src/core/word.vala` making T010 pass (depends on T010)
- [X] T012 [P] Implement structured logging helper in `src/core/logging.vala` (GLib structured logging, constitution V): log levels, message format, no player-identifiable data

**Checkpoint**: Foundation ready — dictionaries bundled, normalization/language/word primitives tested, logging available. User story implementation can now begin.

---

## Phase 3: User Story 1 — Play a complete game round (Priority: P1) 🎯 MVP

**Goal**: A player launches the game, chooses a word length (7–10), and plays a full round with green/orange/red feedback, 8 attempts, dictionary validation, and win/loss detection. Default language comes from the OS locale (settings persistence arrives in US2).

**Independent Test**: CLI scenarios SC-A…SC-F from `quickstart.md` pass; GUI scenarios G-3…G-9 pass with default settings; headless round-flow integration test (T025) green.

### Tests for User Story 1 ⚠️ (write FIRST, ensure they FAIL)

- [X] T013 [P] [US1] Write FAILING unit tests `tests/unit/core/test_scoring.vala` for the two-pass scoring algorithm: basic green/orange/red vectors, repeated-letter rule (surplus occurrences red), win vector (all green) — use vectors from `quickstart.md` SC-A/SC-B/SC-C (FR-004, FR-015). Canonical constraints: data-model.md → `LetterState`, `Guess.evaluations`
- [X] T014 [P] [US1] Write FAILING unit tests `tests/unit/core/test_round.vala` for the Round state machine: 8-attempt limit, win on target match, loss on 8th failed attempt with target reveal, rejected guesses (wrong length / not in dictionary) consume NO attempt, guesses rejected after round end. Canonical constraints: data-model.md → `Round.max_attempts`, `Round.status`, `Round.attempts_used`, `Guess.attempt_index`; state transitions table in data-model.md
- [X] T015 [P] [US1] Write FAILING unit tests `tests/unit/dict/test_dictionary.vala` for Dictionary: load from GResource, membership validation, random target pick returns a word of requested length present in the word list, empty-length error (FR-010, FR-011). Canonical constraints: data-model.md → `Dictionary.words_by_length`, `Dictionary.lookup_set`
- [X] T016 [P] [US1] Write FAILING contract tests `tests/integration/test_cli.vala` for `oxymot-cli` `evaluate`/`validate`/`pick`/`version`: exit codes 0/1/2/3/4/5, text + JSON output schemas exactly per `contracts/cli.md`

### Implementation for User Story 1

- [X] T017 [US1] Implement two-pass scoring in `src/core/scoring.vala` making T013 pass: pass 1 exact-position greens (consume target occurrences), pass 2 orange while unmatched occurrence remains else red (FR-015) (depends on T011, T013)
- [X] T018 [US1] Implement Round state machine in `src/core/round.vala` making T014 pass: `new_round(language, length)`, `submit_guess(word)` with V-G1 length + V-G2 dictionary rejection (no attempt consumed), WON/LOST transitions, target reveal data (FR-005, FR-006, FR-011, FR-014) (depends on T014, T017, T019)
- [X] T019 [US1] Implement Dictionary in `src/dict/dictionary.vala` making T015 pass: GResource load with fatal structured error on failure, hash-set membership, per-length lists, uniform random `pick_target` (research R-07/R-08) (depends on T005, T007, T009, T015)
- [X] T020 [US1] Implement `oxymot-cli` in `src/cli/main.vala` making T016 pass: commands `evaluate`, `validate`, `pick`, `version`; args → stdout, errors → stderr, `--format text|json`; no game logic in the CLI layer — forward to libraries only (constitution II; `contracts/cli.md`) (depends on T017, T018, T019)
- [X] T021 [US1] Implement minimal `src/ui/starting-page.vala`: word-length selector (7–10, default 7) + Play button; language taken from OS-locale default (T009), NO persistence yet (arrives in US2) (depends on T009, T004)
- [X] T022 [US1] Implement `src/ui/game-page.vala`: 8×N grid, A–Z-only keyboard input (other keys ignored), Enter validates / Backspace deletes, green/orange/red cell feedback with letters visible, message area for rejections, `Attempt X/8` indicator (FR-002, FR-003, FR-004, FR-005, FR-013, FR-014; `contracts/ui.md` GamePage) (depends on T018, T019)
- [X] T023 [US1] Implement `src/ui/end-round-dialog.vala` win/loss variants: win shows attempts used, loss reveals target word (FR-006; `contracts/ui.md` EndRoundDialog) (depends on T018)
- [X] T024 [US1] Wire structured logging into round lifecycle using T012 helper: `new_round` (language, length), each accepted guess (attempt index), WON/LOST transitions, dictionary load word count — in `src/core/round.vala` and `src/dict/dictionary.vala` (constitution V) (depends on T012, T018, T019)
- [X] T025 [US1] Add headless integration test `tests/integration/test_game_flow.vala` covering acceptance scenarios US-1.1…US-1.6 end-to-end via `liboxymot-core` + `liboxymot-dict` (no GUI): round start with length, valid guess feedback, win, 8th-attempt loss with reveal, dictionary rejection, wrong-length rejection (depends on T018, T019)

**Checkpoint**: User Story 1 fully functional and testable independently — `meson test -C build` green; SC-A…SC-F and G-3…G-9 (default language) pass. This is the MVP.

---

## Phase 4: User Story 2 — Configure language and word length via settings (Priority: P2)

**Goal**: A player opens the settings on the starting page to change game language (FR/EN, OS-locale default with English fallback) and word length; settings persist across restarts; language cannot be changed mid-round.

**Independent Test**: `contracts/settings.md` validation targets 1–5 pass; GUI scenarios G-1, G-2, G-10, G-12, G-13 pass; US1 regression suite still green.

### Tests for User Story 2 ⚠️ (write FIRST, ensure they FAIL)

- [X] T026 [P] [US2] Write FAILING integration tests `tests/integration/test_settings.vala` per `contracts/settings.md`: first launch with locale `fr_FR` persists `language='fr'`; locale `de_DE` persists `language='en'` (fallback); `word-length` outside 7–10 rejected by schema range; values persist across restarts. Canonical constraints: data-model.md → `Settings.language`, `Settings.word_length`
- [X] T027 [P] [US2] Write FAILING UI integration test `tests/integration/test_settings_lock.vala` for the mid-round settings lock (US-2.4, FR-008): during a round, no settings control is reachable and no code path writes GSettings keys

### Implementation for User Story 2

- [X] T028 [US2] Create `data/org.oxymot.gschema.xml` exactly per `contracts/settings.md` (schema `org.oxymot`, path `/org/oxymot/`, keys `language` enum fr/en default `'en'`, `word-length` int range 7–10 default 7) + install/compile schema via `data/meson.build` (depends on T026)
- [X] T029 [US2] Rework `src/ui/starting-page.vala` into the full settings page: language selector (Français/English) + word-length selector, both persisted via GSettings on change; first-launch OS-locale mapping applied once then persisted (FR-007, FR-008; `contracts/ui.md` StartingPage) (depends on T021, T028)
- [X] T030 [US2] Wire Settings into round creation in `src/core/round.vala` + `src/ui/starting-page.vala`: read GSettings at `new_round`; enforce starting-page-only mutation so mid-round writes are impossible by construction (FR-008) (depends on T018, T029)
- [X] T031 [US2] Regression run via `meson test -C build`: re-execute T025 (`tests/integration/test_game_flow.vala`) + SC-A…SC-F (`quickstart.md`) with settings-driven configuration; confirm US1 behavior unchanged (depends on T030)

**Checkpoint**: User Stories 1 AND 2 both work independently — settings persist, language switch affects subsequent rounds only, mid-round lock verified.

---

## Phase 5: User Story 3 — Start a new round after a game ends (Priority: P3)

**Goal**: After a round ends (win or loss), the player starts a new round without restarting the application, reusing current settings.

**Independent Test**: GUI scenario G-11 passes; headless replay integration test (T032) green.

### Tests for User Story 3 ⚠️ (write FIRST, ensure they FAIL)

- [X] T032 [P] [US3] Write FAILING integration test `tests/integration/test_replay.vala`: after WON and after LOST, `new_round` resets attempts to 0, clears guesses, picks a new target matching current settings (FR-012). Canonical constraint: data-model.md → `Round` state transitions (`WON`/`LOST` → `IN_PROGRESS`)

### Implementation for User Story 3

- [X] T033 [US3] Add **Play again** and **Back to start** buttons to `src/ui/end-round-dialog.vala` with navigation per `contracts/ui.md` flow (Play again → GamePage new round; Back to start → StartingPage) (depends on T023, T032)
- [X] T034 [US3] Wire `new_round` reset from `src/ui/end-round-dialog.vala` through current Settings into `src/ui/game-page.vala` (fresh grid, new target, same settings) (depends on T030, T033)

**Checkpoint**: All user stories independently functional — full launch → play → end → replay loop works.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories and final delivery requirements

- [X] T035 [P] Create `packaging/flatpak/org.oxymot.json` (GNOME runtime, bundled GResource dictionaries work sandboxed) per research R-10
- [X] T036 [P] Create `packaging/snap/snapcraft.yaml` (GNOME platform snap) per research R-10 — constitution Technology Constraints require BOTH
- [X] T037 [P] Write `README.md`: build/test/run instructions, dictionary preparation pipeline, license attribution summary (MPL 2.0 FR / Unlicense EN), project structure overview
- [ ] T038 Run full `quickstart.md` validation: SC-A…SC-F, G-1…G-13, Flatpak + Snap install runs; verify spec success criteria SC-001…SC-005 (depends on all previous tasks)
- [X] T039 [P] Performance check against plan.md goals: dictionary load < 500 ms, guess evaluation < 50 ms, UI responsive; optimize only if measurements fail (constitution VII)
- [X] T040 Final constitution-I review: confirm no game logic lives in `src/ui/` or `src/cli/` (thin layers only); clean up scaffolding; update code comments/docs

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion — BLOCKS all user stories
- **User Stories (Phase 3–5)**: All depend on Foundational completion; then sequential in priority order (P1 → P2 → P3) because US2 reworks US1's starting page and US3 builds on US1's end dialog
- **Polish (Phase 6)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Starts after Foundational — no dependency on other stories. Delivers the MVP.
- **User Story 2 (P2)**: Starts after US1 (reworks `starting-page.vala` from T021 and wires settings into T018's round creation) — independently testable via settings contract targets.
- **User Story 3 (P3)**: Starts after US1 (extends T023's end dialog); uses US2's settings wiring (T030) for "same settings" replay.

### Within Each User Story

- Tests MUST be written and FAIL before implementation (constitution III)
- Models before services; core libraries before CLI; CLI/core before UI
- Story complete (checkpoint green) before moving to next priority

### Parallel Opportunities

- Phase 1: T003 ∥ T004 (after T001/T002)
- Phase 2: T006 ∥ T008 ∥ T010 ∥ T012 (test tasks, different files); T007/T009/T011 each depend only on their own test task
- Phase 3: T013 ∥ T014 ∥ T015 ∥ T016 (all test tasks, different files)
- Phase 4: T026 ∥ T027
- Phase 6: T035 ∥ T036 ∥ T037 ∥ T039

---

## Parallel Example: User Story 1

```bash
# Launch all US1 test tasks together (different files, all must FAIL first):
Task: "T013 [US1] Write FAILING unit tests tests/unit/core/test_scoring.vala"
Task: "T014 [US1] Write FAILING unit tests tests/unit/core/test_round.vala"
Task: "T015 [US1] Write FAILING unit tests tests/unit/dict/test_dictionary.vala"
Task: "T016 [US1] Write FAILING contract tests tests/integration/test_cli.vala"

# Then implement in dependency order:
# T019 (dictionary) → T017 (scoring) → T018 (round) → T020 (CLI) → T021/T022/T023 (UI) → T024/T025
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001–T004)
2. Complete Phase 2: Foundational (T005–T012) — CRITICAL, blocks all stories
3. Complete Phase 3: User Story 1 (T013–T025)
4. **STOP and VALIDATE**: `meson test -C build` green; play a full round via GUI and CLI
5. Deploy/demo if ready — a playable Oxymot game with OS-default language

### Incremental Delivery

1. Setup + Foundational → foundation ready
2. + US1 → test independently → demo (MVP!)
3. + US2 → test independently → demo (multilingual + persistence)
4. + US3 → test independently → demo (replay loop)
5. + Polish → package Flatpak + Snap → full quickstart validation

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. US1 test tasks (T013–T016) in parallel, then pair on implementation
3. US2 and US3 are sequentially dependent on US1 files — single developer or careful file-level coordination
4. Polish packaging tasks (T035–T037) fully parallelizable

---

## Notes

- [P] tasks = different files, no dependencies on incomplete tasks
- [USx] label maps task to user story for traceability
- Test tasks must FAIL before their implementation tasks start (constitution III — red-green-refactor)
- `data-model.md → Entity.field` citations are the canonical constraint source; do not duplicate constraint prose
- Commit after each task or logical group
- Stop at any checkpoint to validate the story independently
- Dictionary licenses: keep `data/dictionaries/NOTICE.md` accurate (MPL 2.0 requires it for the French list)
