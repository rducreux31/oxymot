# Tasks: Game UI Ergonomics

**Input**: Design documents from `/specs/010-ui-ergonomics/` (plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/i18n-catalog.md, contracts/ui-accessibility.md, quickstart.md

**Tests**: REQUIRED by constitution principle III (TDD) for the new non-IHM component `liboxymot-i18n` — tests written first, user-approved, observed RED, then implemented. IHM changes are validated manually per the active 2026-12-29 constitution exception (scenarios in quickstart.md section B).

**Organization**: Tasks are grouped by user story (US1–US4 from spec.md) to enable independent implementation and validation of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: US1–US4 (maps to user stories in spec.md); Setup/Foundational/Polish phases have no story label
- Exact file paths included in every task

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the `liboxymot-i18n` library skeleton and build wiring (research R-01; plan.md → Project Structure).

- [X] T001 Create `src/i18n/meson.build` (static_library `oxymot-i18n` + `vala_vapi`, mirroring `src/dict/meson.build` pattern, GLib/GIO/GObject deps only) and register `subdir('i18n')` in `src/meson.build` with build order dict → i18n → core → ui
- [X] T002 Create `tests/unit/i18n/meson.build` (test wiring mirroring `tests/unit/core/meson.build`) and register `subdir('i18n')` in `tests/unit/meson.build`
- [X] T003 Add `liboxymot-i18n` consumer wiring in `src/ui/meson.build` (`--vapidir`/`--pkg oxymot-i18n` in vala_args, dependency in dependencies) — depends on T001

**Checkpoint**: `meson setup build && meson compile -C build` succeeds with the empty library skeleton.

---

## Phase 2: Foundational — liboxymot-i18n catalog (TDD, blocking for US2/US3/US4)

**Purpose**: Implement the GTK-free string catalog library that US2, US3 and US4 all consume. Follows constitution III: tests FIRST, user approval, RED, then implementation. Canonical string inventory: `contracts/i18n-catalog.md`. Entity constraints: `data-model.md` → StringId (rules V-I18N-1…V-I18N-4) and Catalog (format helpers).

**⚠️ CRITICAL**: US2/US3/US4 cannot begin until this phase is GREEN. US1 (Phase 3) is independent and may proceed after Phase 1.

### Tests first (RED) ⚠️

- [X] T004 [P] Write `tests/unit/i18n/test_catalog.vala` — completeness test iterating every `StringId` value asserting non-empty FR and EN variants (data-model.md → StringId, rule V-I18N-1; inventory per contracts/i18n-catalog.md)
- [X] T005 [P] Write `tests/unit/i18n/test_format.vala` — format helper tests: variable substitution (attempts, countdown, loss body, cell announcements) and singular/plural selection for win body (1 vs 2+ attempts, FR and EN) (data-model.md → Catalog.format_* helpers, rules V-I18N-2/V-I18N-3)
- [X] T006 [P] Write `tests/unit/i18n/test_language_switch.vala` — lookup returns the variant of the requested `Oxymot.Dict.Language` (FR vs EN) for representative IDs
- [X] T007 Write `tests/integration/test_i18n_settings.vala` + register it in `tests/integration/meson.build` — headless integration test: language derived from `Oxymot.Core.Settings.language` (GSETTINGS_BACKEND=memory pattern of `tests/integration/test_settings.vala`) selects matching catalog variants

**🔴 RED gate**: run `meson test -C build` — the new suites must FAIL (library not yet implemented). Obtain user approval of the tests before proceeding (constitution III).

### Implementation (GREEN)

- [X] T008 Implement the full `StringId` enum in `src/i18n/string-id.vala` — every ID from contracts/i18n-catalog.md (starting page, game page, dialogs, end-of-round, accessibility announcements) (data-model.md → StringId entity)
- [X] T009 Implement `Oxymot.I18n.Catalog` in `src/i18n/catalog.vala` — `get_string(Language, StringId)`, `format_attempts`, `format_countdown`, `format_win_body` (singular/plural + word after blank line), `format_loss_body`, `format_cell_announcement`, `format_discovery_announcement` (data-model.md → Catalog entity; contracts/i18n-catalog.md → Format helpers section). The `RejectReason → StringId` mapping is NOT part of this library (UI-layer helper, see T014) — liboxymot-i18n depends only on liboxymot-dict
- [X] T010 Run `meson test -C build` — new suites GREEN and all pre-existing suites still pass (regression)

**Checkpoint**: Foundation ready — catalog library complete and tested; US2/US3/US4 can begin. US1 could already be done in parallel.

---

## Phase 3: User Story 1 — Definition placement (Priority: P1) 🎯 MVP

**Goal**: On the game page, the definition sits between the discovered-letters row and the guess grid; everything else unchanged (spec FR-001…FR-003; research R-05; contracts/ui-accessibility.md §A).

**Independent Test**: quickstart.md §B1 — zone order verified visually in both languages and all difficulties; definition stable while discovery row updates; no overlap at min/max window sizes.

### Implementation for User Story 1

- [X] T011 [US1] In `src/ui/game-page.vala` constructor, move the `append(definition_label)` call to after `append(discovery_grid)` + `update_discovery_row()` and before the guess-grid `append(grid)` — single reordered statement, no other change (research R-05)
- [ ] T012 [US1] Manual validation per quickstart.md §B1 (both languages, all difficulty modes, min/max window sizes); record results

**Checkpoint**: US1 fully functional and validated independently — deployable MVP increment.

---

## Phase 4: User Story 2 — FR/EN interface translation (Priority: P1)

**Goal**: Every player-facing string rendered from the catalog in the language of `Settings.language`; live switch on the starting page; fixed per round (spec FR-004…FR-006; research R-06/R-07; contracts/i18n-catalog.md; contracts/ui-accessibility.md §E).

**Independent Test**: quickstart.md §B2 — full manual pass in FR and EN (starting page live switch, round, rejections, timeout, both confirmations, win 1 attempt / win 2+ attempts / loss dialogs) + grep check that no hardcoded player-facing literal remains in `src/ui/`.

### Implementation for User Story 2

- [X] T013 [US2] `src/ui/starting-page.vala`: replace all hardcoded labels/buttons with catalog strings; add private `retranslate()` applied at construction and on every language-dropdown change (rebuilds the difficulty dropdown `Gtk.StringList` preserving selection; language endonyms « Français »/« English » never translate) (research R-07)
- [X] T014 [US2] `src/ui/game-page.vala`: render attempts indicator, countdown, Abandon/Quit buttons and rejection messages via the catalog (`Catalog.format_attempts`, `format_countdown`) plus a UI-layer `RejectReason → StringId` mapping helper (per data-model.md Catalog note; keeps liboxymot-i18n dependent only on liboxymot-dict); language read once at construction from Settings (fixed for the round)
- [X] T015 [US2] `src/ui/confirm-dialog.vala` + `src/ui/main.vala`: quit-mid-round and abandon confirmation headings/bodies/labels via the catalog (dialog behavior — DESTRUCTIVE confirm, default cancel — unchanged per contracts/ui-accessibility.md §B)
- [X] T016 [US2] `src/ui/end-round-dialog.vala`: win/loss/abandoned headings and bodies via the catalog, including `format_win_body` singular/plural handling (FR « 1 essai » / « 2 essais »)
- [X] T017 [US2] Remove `RejectReason.to_message()` from `src/core/round.vala` (research R-06) — FIRST verify no existing test references its literal strings (`grep -rn "to_message" tests/ src/`); if a test does, update it to assert on the enum instead. Game-logic behavior unchanged
- [ ] T018 [US2] Manual validation per quickstart.md §B2 in both languages + grep check (`grep -rn '"[A-Z]' src/ui/` shows no remaining player-facing literals); record results

**Checkpoint**: US2 fully functional and validated independently; US1 still works.

---

## Phase 5: User Story 3 — Keyboard & visual feedback (Priority: P2)

**Goal**: Abandon button destructively styled; Enter starts a round from the starting page; focus visible with logical order; safe default in confirmations (spec FR-007/FR-008; research R-03/R-04; contracts/ui-accessibility.md §B/§C).

**Independent Test**: quickstart.md §B3 — keyboard-only pass: Enter-to-play, visible focus, tab order, destructive styling, safe default focus in confirmations.

### Implementation for User Story 3

- [X] T019 [US3] Add the Adwaita `destructive-action` CSS class to the Abandon button in `src/ui/game-page.vala` (Quit stays neutral) (research R-03)
- [X] T020 [US3] In `src/ui/starting-page.vala`, grab keyboard focus on the Play button when the page is realized (native GTK 4 Enter/Space activation gives Enter-to-play; no custom key controller) (research R-04)
- [X] T021 [US3] Verify focus-ring visibility with the custom CSS in `src/ui/main.vala`; add explicit `:focus` styling ONLY if the existing CSS suppresses outlines (research R-04); verify tab order matches reading order on all pages (expected: GTK 4 default, no code change)
- [ ] T022 [US3] Manual validation per quickstart.md §B3; record results

**Checkpoint**: US3 fully functional and validated independently; US1+US2 still work.

---

## Phase 6: User Story 4 — Accessibility (Priority: P2)

**Goal**: Every control and every game cell exposes localized accessible names/roles/states via the GTK 4 `Gtk.Accessible` API (spec FR-009; research R-02; data-model.md → AccessibleCell; contracts/ui-accessibility.md §D).

**Independent Test**: quickstart.md §B4 — screen reader (Orca) or GTK inspector pass over starting page, game page cells (all states), discovery row, and dialogs, in both languages.

### Implementation for User Story 4

- [X] T023 [US4] `src/ui/starting-page.vala`: set accessible names on all controls (dropdowns, spin button, checkbox, buttons) from catalog strings, refreshed in `retranslate()` (contracts/ui-accessibility.md §D table)
- [X] T024 [US4] `src/ui/game-page.vala`: set accessible role grid/cell on the guess grid, discovery row, and their cells; update localized cell announcements (position + letter + state per data-model.md → AccessibleCell state mapping) wherever visual state is refreshed — construction, accepted guess, rejection, timeout, help reveal (uses `Catalog.format_cell_announcement` / `format_discovery_announcement`)
- [X] T025 [US4] `src/ui/confirm-dialog.vala` + `src/ui/end-round-dialog.vala`: verify heading/body/response accessible names are announced (Adw.AlertDialog native behavior) and set explicit accessible names only where missing
- [ ] T026 [US4] Manual validation per quickstart.md §B4 in both languages; record results

**Checkpoint**: All four user stories independently functional and validated.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Versioning, full regression, and final validation across all stories.

- [X] T027 Bump version 1.5.0 → 1.6.0 in `meson.build` (research R-08, MINOR per constitution VI)
- [X] T028 Full regression: `meson test -C build` — all pre-existing and new suites pass (proves FR-010 / SC-005: no game-logic change)
- [ ] T029 Cross-check spec Success Criteria SC-001…SC-005 against quickstart.md sections A+B results; fix any gap found
- [X] T030 Update `README.md` (and any player-facing docs) to mention FR/EN interface availability if they describe the UI language

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — starts immediately.
- **Foundational (Phase 2)**: Depends on Phase 1. BLOCKS US2, US3, US4 (all consume the catalog). Does NOT block US1.
- **US1 (Phase 3)**: Depends only on Phase 1 — can run in parallel with Phase 2.
- **US2 (Phase 4)**: Depends on Phase 2 (catalog GREEN).
- **US3 (Phase 5)**: Depends on Phase 2 for button labels (T019 uses catalog-translated Abandon label from US2's T014 — if run before US2, use temporary literals and re-wire after); T020/T021 independent of US2.
- **US4 (Phase 6)**: Depends on Phase 2 (announcement format helpers) and on US2's retranslate structure (T023 refreshes names in `retranslate()`).
- **Polish (Phase 7)**: Depends on all stories complete.

### User Story Dependencies

- **US1 (P1)**: independent — parallelizable with everything after Phase 1.
- **US2 (P1)**: depends on Foundational only.
- **US3 (P2)**: mostly independent; T019 aligns with US2's T014 (same file `game-page.vala` — sequence after T014 to avoid conflicts).
- **US4 (P2)**: depends on Foundational + US2 (T013 retranslate, T014 game-page strings — same files, sequence after US2 tasks touching them).

### Within Each User Story

- Foundational tests MUST be written, observed RED, and user-approved before implementation (constitution III).
- Manual validation task is always last in its story phase.
- Story complete (implementation + validation) before moving to the next priority.

### Parallel Opportunities

- T004, T005, T006 (different test files) run in parallel.
- US1 (T011–T012) runs in parallel with Phase 2.
- T013 (starting-page.vala), T015 (confirm-dialog.vala + main.vala), T016 (end-round-dialog.vala) touch different files — parallelizable after T008/T009; T014 and T017 touch game-page.vala / core — sequence separately.
- T019/T020 touch different files — parallelizable (but T019 shares game-page.vala with T014: sequence after it).

---

## Parallel Example: Foundational + US1

```bash
# After Phase 1, launch together:
Task: "T004 [P] Write tests/unit/i18n/test_catalog.vala"
Task: "T005 [P] Write tests/unit/i18n/test_format.vala"
Task: "T006 [P] Write tests/unit/i18n/test_language_switch.vala"
Task: "T011 [US1] Move append(definition_label) in src/ui/game-page.vala"
```

## Parallel Example: User Story 2 (after Foundational GREEN)

```bash
# Different files, launch together:
Task: "T013 [US2] Catalog strings + retranslate() in src/ui/starting-page.vala"
Task: "T015 [US2] ConfirmDialog + main.vala strings"
Task: "T016 [US2] EndRoundDialog strings"
# Then sequentially (shared files):
Task: "T014 [US2] GamePage strings in src/ui/game-page.vala"
Task: "T017 [US2] Remove RejectReason.to_message() from src/core/round.vala"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001–T003).
2. Complete Phase 3: US1 (T011–T012) — the definition move alone is a deployable ergonomics increment.
3. **STOP and VALIDATE**: quickstart.md §B1.
4. Deploy/demo if ready.

### Incremental Delivery

1. Phase 1 + Phase 2 → catalog foundation ready (TDD gate included).
2. Add US1 → validate §B1 → demo (MVP!).
3. Add US2 → validate §B2 → demo (full FR/EN interface).
4. Add US3 → validate §B3 → demo (keyboard/feedback).
5. Add US4 → validate §B4 → demo (accessibility).
6. Phase 7 → version 1.6.0, full regression, release.

### Parallel Team Strategy

With multiple developers:

1. Team completes Phase 1 together.
2. Developer A: Phase 2 (Foundational, TDD gate with user).
3. Once Phase 1 done: Developer B starts US1 in parallel with Phase 2.
4. Once Phase 2 GREEN: Developer A → US2; Developer C → US3 (T020/T021 first).
5. US4 after US2's file-level tasks complete.

---

## Notes

- [P] tasks = different files, no dependencies on incomplete tasks.
- [USn] label maps task to spec.md user story for traceability.
- Constitution III gate: foundational test tasks (T004–T007) require user approval while RED before T008/T009 implementation begins.
- IHM changes (US1, US3, US4, and the UI parts of US2) are validated manually per quickstart.md section B under the active 2026-12-29 constitution exception; do not introduce automated IHM tests without a constitution amendment.
- Commit after each task or logical group; stop at any checkpoint to validate a story independently.
- File-conflict watch: `src/ui/game-page.vala` is touched by T011, T014, T019, T024 — sequence these; `src/ui/starting-page.vala` by T013, T020, T023 — sequence these.
