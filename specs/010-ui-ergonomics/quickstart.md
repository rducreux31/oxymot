# Quickstart Validation Guide: Game UI Ergonomics (feature 010)

Runnable validation scenarios proving the feature works end-to-end. Layer
references: [data-model.md](data-model.md), [contracts/i18n-catalog.md](contracts/i18n-catalog.md),
[contracts/ui-accessibility.md](contracts/ui-accessibility.md).

## Prerequisites

- Existing build environment (Vala, GTK 4, libadwaita, meson) — unchanged.
- Build: `meson setup build && meson compile -C build`
- Run all automated tests: `meson test -C build`
- Run the app: `./build/src/ui/oxymot`

## A. Automated validation (game logic + new i18n library)

1. **Regression — no game-logic change (FR-010, SC-005)**:
   `meson test -C build` — all pre-existing suites (unit-core, unit-dict,
   integration) pass unmodified.
2. **Catalog completeness (V-I18N-1)**: new suite `test_catalog` passes —
   every `StringId` has non-empty FR and EN strings.
3. **Format & plurals (V-I18N-2, V-I18N-3)**: new suite `test_format` passes —
   variable substitution and singular/plural selection (1 vs 2+ attempts,
   FR and EN).
4. **Language switching (catalog unit)**: new suite `test_language_switch`
   passes — lookup returns the variant of the requested `Language`.
5. **Catalog × Settings integration**: new suite `test_i18n_settings` passes —
   the language derived from `Settings.language` selects the matching catalog
   variants (headless, `GSETTINGS_BACKEND=memory` pattern as in
   `tests/integration/test_settings.vala`).

## B. Manual IHM validation (active constitution exception)

Perform each scenario in **both** languages (FR and EN) unless stated otherwise.
Record pass/fail per scenario; all must pass before the feature is complete.

### B1. Definition placement (US1, SC-001)

1. Start a round. Verify top-to-bottom order: attempts/countdown → discovered-
   letters row → definition → guess grid → message area → buttons.
2. Submit guesses that discover letters. Verify the definition stays in place
   and the discovery row updates above it without displacing anything.
3. Resize the window to minimum and maximum supported sizes. Verify the
   definition wraps, stays centered, and never overlaps the discovery row or
   the grid.
4. Repeat in the other language and at each difficulty level.

### B2. Full localization pass (US2, SC-002)

1. On the starting page, switch the language dropdown. Verify ALL texts update
   immediately: labels, difficulty items, help checkbox, Play/Quit buttons.
2. Play a full round in French: verify attempts indicator ("Essai 1/8"),
   countdown ("Temps restant : 60s"), Abandon/Quitter buttons.
3. Trigger each rejection (wrong length, not in dictionary, invalid characters)
   and an attempt timeout. Verify each message is in French per the catalog.
4. Open the quit confirmation (window X mid-round) and the abandon
   confirmation. Verify headings, bodies, and buttons in French; verify the
   safe action (Annuler) has default focus and the destructive action is
   visually marked.
5. Finish a round (win with 1 attempt, win with 2+ attempts, loss). Verify
   dialog texts in French, including plural agreement ("1 essai" / "2 essais").
6. Repeat steps 1–5 with English selected: all strings in English.
7. Grep check during implementation review: no hardcoded player-facing literal
   remains in `src/ui/`.

### B3. Keyboard & visual feedback (US3, SC-003)

1. Launch the app. Verify the Play button has visible focus; press Enter → a
   round starts with the current settings.
2. Tab through the starting page: focus is always visible and follows the
   reading order (language → length → difficulty → help → Play → Quit).
3. On the game page, verify the Abandon button is visually distinct
   (destructive styling) from Quit.
4. Open the abandon confirmation: verify default focus is on Cancel, not on the
   destructive action; Escape cancels.
5. Verify in-round typing still works exactly as before (A–Z, Enter, Backspace)
   and focus returns to the page after dialogs.

### B4. Accessibility (US4, SC-004)

With a screen reader (Orca) or the GTK inspector's accessibility view:

1. Starting page: each option announces its label and current value, in the
   selected language.
2. Game page: focus a guess-grid cell → announcement gives row, column,
   letter/state (e.g., "Ligne 2, colonne 3 : A, bonne position" after an
   accepted guess; "vide" before). Verify announcements update after each
   accepted guess, rejection, and timeout (expired state).
3. Discovery row: cells announce column, letter, discovered/empty state.
4. Dialogs: heading, body, and button names are announced, in the round's
   language.
5. Repeat key checks in the other language.

## C. Definition of done

- All automated suites in section A pass.
- All manual scenarios in section B pass in both languages.
- Version bumped to 1.6.0 in `meson.build`.
- No changes to game logic, settings schema, dictionaries, or logging
  (verified by A1 + code review).
