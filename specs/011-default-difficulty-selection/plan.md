# Implementation Plan: Default Difficulty Selected at Startup

**Branch**: `011-default-difficulty-selection` | **Date**: 2026-12-30 | **Spec**: [spec.md](./spec.md)

## Summary

Fix the starting-page difficulty selector so that exactly one difficulty level is
always visibly selected at application startup (never "None"). Root cause
(research R-01): `StartingPage` constructs the difficulty `Gtk.DropDown` with a
`null` model (`new Gtk.DropDown(null, null)`) and sets `selected` before any
model exists; GTK clamps that to `GTK_INVALID_LIST_POSITION`, and `retranslate()`
then reads back and re-applies the invalid position after installing the model,
leaving the dropdown with no selected item. The fix builds the localized model at
construction time (same pattern as the language dropdown), sets the initial
selection from `settings.difficulty` via tested index-mapping helpers, and makes
`retranslate()` fall back to the persisted difficulty whenever the current
selection is invalid. Pure mapping/fallback logic moves into the GTK-free
`Oxymot.Dict` library so it is covered by automated unit tests (constitution I & III);
the GTK wiring itself is validated manually (constitution III temporary exception).

## Technical Context

**Language/Version**: Vala (GNOME stack), built with Meson

**Primary Dependencies**: GTK 4 (`Gtk.DropDown`, `Gtk.StringList`,
`Gtk.PropertyExpression`), GLib/GIO (`GLib.Settings`), project libraries
`liboxymot-core`, `liboxymot-dict`, `liboxymot-i18n`

**Storage**: GSettings schema `org.oxymot`, key `difficulty` (string choices
`easy`/`medium`/`hard`, default `"medium"`) — already defined by feature 008
(`data/org.oxymot.gschema.xml`, `specs/008-difficulty-modes/contracts/settings.md`).
No schema change required.

**Testing**: GLib `Test` framework via Meson (`meson test -C builddir`).
Unit tests: `tests/unit/dict/test_difficulty.vala`,
`tests/unit/core/test_settings.vala`. Integration: `tests/integration/`.
IHM rendering/navigation: manual validation only (constitution III temporary
exception, 2026-12-29).

**Target Platform**: GNOME desktop (Linux), distributed as Snap and Flatpak

**Project Type**: desktop-app (GTK 4 / Vala) with library-first core

**Performance Goals**: Not applicable — startup UI state fix; no perf targets.

**Constraints**:
- Game logic and settings libraries MUST remain GTK-free and headlessly testable
  (constitution I).
- TDD red-green is mandatory for the non-IHM parts (constitution III): tests
  written and failed before implementation.
- No player-facing string changes; all labels come from the i18n catalog.
- Logs MUST NOT contain the target word or guesses (constitution V) — unchanged.

**Scale/Scope**: Single bug fix touching `src/ui/starting-page.vala`, one small
addition to `src/dict/difficulty.vala`, and their unit tests.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
|-----------|------|--------|
| I. Library-First | New logic (index mapping, invalid-selection fallback) lives in `Oxymot.Dict`, self-contained and independently testable | PASS |
| II. IHM-Only Game Interface | No CLI or headless player interface added; changes are to the GNOME UI and its supporting library | PASS |
| III. Test-First | Unit tests for the new `Oxymot.Dict` helpers written first (red-green). IHM wiring covered by documented manual validation (temporary exception 2026-12-29) | PASS |
| IV. Integration Testing | Existing settings/difficulty integration tests must keep passing; no new inter-module contracts beyond the UI contract amendment | PASS |
| V. Observability | No new logging; no target word/guess data involved | PASS |
| VI. Versioning | Bug fix → BUILD bump at release time (MAJOR.MINOR.BUILD); no breaking change | PASS |
| VII. Simplicity | Minimal change: reuse the language-dropdown construction pattern; no new abstractions beyond two small mapping helpers | PASS |

No violations; Complexity Tracking not required.

## Project Structure

### Documentation (this feature)

```text
specs/011-default-difficulty-selection/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Phase 1 output (/speckit-plan command)
│   └── ui.md            # UI contract amendment (selector always shows a selection)
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── dict/
│   └── difficulty.vala        # ADD: DifficultyLevel ↔ dropdown-index helpers + fallback resolution
├── core/
│   └── settings.vala           # unchanged (difficulty property already correct)
└── ui/
    └── starting-page.vala      # FIX: build dropdown model at construction; valid initial selection

tests/
├── unit/
│   └── dict/
│       └── test_difficulty.vala  # ADD: tests for the new helpers (TDD, written first)
└── integration/
    └── test_difficulty_flow.vala # unchanged, must keep passing

data/
└── org.oxymot.gschema.xml       # unchanged
```

**Structure Decision**: Single project (DEFAULT). The fix follows the existing
library-first layout: pure selection-resolution logic in `src/dict/difficulty.vala`
(GTK-free, unit-tested), GTK wiring confined to `src/ui/starting-page.vala`
(manually validated per the constitution's temporary IHM-test exception).

## Phase 0 — Research

See [research.md](./research.md). All unknowns resolved:

- **R-01 (root cause)**: confirmed by code reading — model-less `Gtk.DropDown`
  clamps `selected` to `GTK_INVALID_LIST_POSITION`; `retranslate()` propagates it.
- **R-02 (fix pattern)**: construct the dropdown with its localized
  `Gtk.StringList` model and `PropertyExpression` at construction time, exactly
  like the language dropdown already does; set `selected` from
  `settings.difficulty` before connecting `notify["selected"]`.
- **R-03 (fallback)**: when `retranslate()` finds `selected ==
  Gtk.INVALID_LIST_POSITION`, resolve the index from the persisted
  `settings.difficulty` instead of propagating the invalid position.

## Phase 1 — Design & Contracts

See [data-model.md](./data-model.md), [contracts/ui.md](./contracts/ui.md), and
[quickstart.md](./quickstart.md).

### Design summary

1. **`src/dict/difficulty.vala`** (GTK-free, TDD):
   - `difficulty_to_index(DifficultyLevel) → uint` : EASY→0, MEDIUM→1, HARD→2.
   - `difficulty_from_index(uint) → DifficultyLevel` : 0→EASY, 1→MEDIUM, 2→HARD;
     any other value throws `DifficultyError.UNKNOWN_VALUE`.
   - `resolve_selected_index(uint current, DifficultyLevel stored) → uint` :
     returns `current` when it is a valid index (< 3), otherwise the index of
     `stored`. (`GTK_INVALID_LIST_POSITION` is `uint.MAX`; treated as invalid
     without referencing GTK.)
2. **`src/ui/starting-page.vala`**:
   - Constructor: build `diff_model`/`diff_expr` from the current language
     catalog strings and pass them to `new Gtk.DropDown(diff_model, diff_expr)`;
     set `difficulty_dropdown.selected = difficulty_to_index(settings.difficulty)`
     before connecting `notify["selected"]`; the notify handler uses
     `difficulty_from_index` (defensive catch → ignore invalid).
   - `retranslate()`: replace `current_selection` propagation with
     `resolve_selected_index(difficulty_dropdown.selected, settings.difficulty)`.
3. **Tests (written first, red-green)**:
   - `tests/unit/dict/test_difficulty.vala`: index round-trips for all three
     levels; `difficulty_from_index` rejects invalid indices (3, `uint.MAX`);
     `resolve_selected_index` returns the current index when valid and the stored
     index when current is invalid (`uint.MAX`) or out of range.

### Post-design Constitution Check

| Principle | Status |
|-----------|--------|
| I. Library-First | PASS — helpers in `Oxymot.Dict`, no GTK dependency |
| II. IHM-Only | PASS — no new player interface |
| III. Test-First | PASS — unit tests planned before implementation; IHM wiring manual-only per active exception |
| IV. Integration Testing | PASS — existing integration tests unchanged and re-run |
| V. Observability | PASS — no logging changes |
| VI. Versioning | PASS — BUILD bump at release |
| VII. Simplicity | PASS — three small static helpers, one constructor fix |

## Complexity Tracking

No violations to justify.
