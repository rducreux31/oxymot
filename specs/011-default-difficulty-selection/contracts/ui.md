# Contract: UI (amended) — difficulty selector always shows a selection

**Date**: 2026-12-30
**Feature**: `011-default-difficulty-selection`
**Implements**: spec FR-001…FR-007; research R-01…R-03.
**Extends**: `specs/008-difficulty-modes/contracts/ui.md` (all existing flows
unchanged) and `specs/001-oxymot-game/contracts/ui.md`.

## Starting page — difficulty selector (amended)

- The difficulty control (Easy / Medium / Hard, labels localized per active
  language) MUST always display exactly one selected item whenever the starting
  page is visible. "None" / empty selection is not a renderable state (FR-001).
- Initial selection at page construction: the index of the persisted
  `difficulty` setting (schema default `"medium"` on first launch) (FR-002,
  FR-003).
- The dropdown model (localized labels) is installed at construction time,
  before the initial selection is assigned; the initial assignment happens
  before the change handler is connected, so merely showing the page never
  writes to settings.
- On live retranslation (language change), the rebuilt model preserves the
  current selection; if the current selection is invalid (no selection), the
  selection resolves to the persisted difficulty (FR-004, FR-006).
- Changing the selection persists immediately and applies to the next round
  (FR-007); the mid-round lock remains structural (starting page only reachable
  between rounds).
- Keyboard accessibility and screen-reader labelling unchanged
  (`contracts/ui-accessibility.md §D`).

## Library contract (new, GTK-free)

`Oxymot.Dict` (`src/dict/difficulty.vala`) exposes:

| Function | Contract |
|----------|----------|
| `difficulty_to_index(DifficultyLevel) → uint` | EASY→0, MEDIUM→1, HARD→2. Total. |
| `difficulty_from_index(uint) → DifficultyLevel` | 0→EASY, 1→MEDIUM, 2→HARD; any other value throws `DifficultyError.UNKNOWN_VALUE`. |
| `resolve_selected_index(uint current, DifficultyLevel stored) → uint` | Returns `current` when `current < 3`, otherwise `difficulty_to_index(stored)`. Total; never returns an invalid index. |

These helpers MUST NOT depend on GTK; they are unit-tested headlessly
(`tests/unit/dict/test_difficulty.vala`).

## Test contract

- New unit tests (written first, red-green): index round-trips for all three
  levels; `difficulty_from_index` rejects `3` and `uint.MAX`;
  `resolve_selected_index` returns the current index when valid and the stored
  index when current is `uint.MAX` or `≥ 3`.
- Existing tests unchanged and re-run: `tests/unit/core/test_settings.vala`,
  `tests/unit/dict/test_difficulty.vala` (pre-existing cases),
  `tests/integration/test_difficulty_flow.vala`,
  `tests/integration/test_settings_lock.vala`.
- Manual IHM validation (constitution III temporary exception): scenarios in
  [quickstart.md](../quickstart.md) §Manual IHM validation are REQUIRED and
  must not be claimed as performed unless actually executed.
