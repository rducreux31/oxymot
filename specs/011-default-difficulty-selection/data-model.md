# Data Model: Default Difficulty Selected at Startup

**Date**: 2026-12-30
**Feature**: `011-default-difficulty-selection`
**Extends**: `specs/008-difficulty-modes/data-model.md` (DifficultyLevel,
RoundSettings.difficulty, Settings.difficulty — all unchanged).

## Entities

### DifficultyLevel (existing, unchanged)

Enum `EASY / MEDIUM / HARD` in `Oxymot.Dict` (`src/dict/difficulty.vala`).
Persisted via GSettings key `difficulty` (`"easy"`/`"medium"`/`"hard"`, default
`"medium"`). No change in this feature.

### Dropdown index mapping (new, derived data)

A position index in the starting-page difficulty selector. Pure derived data,
not persisted:

| Index | DifficultyLevel |
|-------|-----------------|
| 0     | EASY            |
| 1     | MEDIUM          |
| 2     | HARD            |

Validation rules:
- `difficulty_to_index(level)` is total: every level maps to exactly one index.
- `difficulty_from_index(i)` is partial: defined only for `i ∈ {0,1,2}`; any
  other value (including `uint.MAX`, the GTK "no selection" sentinel) throws
  `DifficultyError.UNKNOWN_VALUE`.
- `resolve_selected_index(current, stored)`: returns `current` if
  `current < 3`, else `difficulty_to_index(stored)`. Total function; never
  returns an invalid index when `stored` is a valid level.

### Difficulty preference (existing, unchanged)

Player's chosen level, persisted across sessions via GSettings. Absent on
first launch → schema default `"medium"` applies. Unknown stored string →
`Settings.difficulty` defensively returns `MEDIUM` (existing behavior,
feature 008). This feature adds no new persisted state.

## State transitions

None new. The selector state machine becomes: exactly one valid index at all
times while the starting page is visible (previously: possibly
`GTK_INVALID_LIST_POSITION` after construction, which rendered as "None").
