# Research: Default Difficulty Selected at Startup

**Date**: 2026-12-30
**Feature**: `011-default-difficulty-selection`

## R-01: Root cause of the "None" display at startup

- **Decision**: The bug is in `src/ui/starting-page.vala`. The difficulty
  `Gtk.DropDown` is constructed with a null model
  (`difficulty_dropdown = new Gtk.DropDown(null, null);`) and
  `difficulty_dropdown.selected` is assigned immediately afterwards, while the
  dropdown still has no model. GTK clamps `selected` to the number of items in
  the model; with no model the only valid value is
  `GTK_INVALID_LIST_POSITION` (`uint.MAX`), so the assignment does not stick.
  Later, `retranslate()` (called at the end of the constructor) reads
  `uint current_selection = difficulty_dropdown.selected;` — which is
  `GTK_INVALID_LIST_POSITION` — installs the localized model, and re-applies
  `difficulty_dropdown.selected = current_selection;`, i.e. the invalid
  position. The dropdown therefore ends up with no selected item and displays
  "None".
- **Rationale**: Confirmed by reading the constructor and `retranslate()`
  side by side. The language dropdown does not suffer this bug because it is
  constructed WITH its model (`new Gtk.DropDown(lang_model, expr)`) before
  `selected` is set.
- **Alternatives considered**:
  - Only fixing `retranslate()` (fallback when selection is invalid) — would
    mask the symptom but leave the constructor writing an invalid selection
    first; rejected in favor of fixing both spots.
  - Setting the model twice (constructor + retranslate) without helpers —
    rejected: index↔level mapping would be duplicated in three places
    (constructor switch, notify handler, retranslate), which is how the bug
    slipped in.

## R-02: Fix pattern for dropdown construction

- **Decision**: Build the localized `Gtk.StringList` model and
  `Gtk.PropertyExpression` in the constructor (from the current language's
  catalog strings) and pass them to `new Gtk.DropDown(diff_model, diff_expr)`,
  exactly like the language dropdown. Set
  `selected = difficulty_to_index(settings.difficulty)` BEFORE connecting
  `notify["selected"]` so that showing the page does not itself write to
  settings (existing pattern, kept).
- **Rationale**: Consistency with the working language selector; single
  construction path; the model always exists when `selected` is assigned.
- **Alternatives considered**: keeping `new Gtk.DropDown(null, null)` and
  calling `set_model` before setting `selected` — functionally equivalent but
  less consistent with the file's existing style.

## R-03: Fallback when the current selection is invalid

- **Decision**: Add a GTK-free helper
  `resolve_selected_index(uint current, DifficultyLevel stored) → uint` in
  `src/dict/difficulty.vala`: returns `current` when `current < 3`, otherwise
  the index of `stored`. `retranslate()` uses it instead of propagating
  `difficulty_dropdown.selected` verbatim. `GTK_INVALID_LIST_POSITION`
  (`uint.MAX`) is handled as "invalid" without naming GTK in the library.
- **Rationale**: Defense in depth — even if some future code path leaves the
  dropdown in an invalid state, the displayed selection always resolves to the
  persisted difficulty (spec FR-004, FR-006). Keeping the helper in
  `Oxymot.Dict` makes it headlessly unit-testable (constitution I & III).
- **Alternatives considered**:
  - Inline fallback in `retranslate()` only — rejected: untestable headlessly
    and duplicates mapping knowledge in the UI layer.
  - Making `Settings.difficulty` return MEDIUM on unknown strings — already
    the existing defensive behavior; not the bug's location.

## R-04: Test strategy

- **Decision**: TDD on the new `Oxymot.Dict` helpers
  (`difficulty_to_index`, `difficulty_from_index`, `resolve_selected_index`)
  in `tests/unit/dict/test_difficulty.vala` (red-green per constitution III).
  The GTK wiring in `starting-page.vala` is covered by the manual validation
  scenarios in [quickstart.md](./quickstart.md) (constitution III temporary
  exception, 2026-12-29). Existing integration tests
  (`tests/integration/test_difficulty_flow.vala`,
  `tests/unit/core/test_settings.vala`) must keep passing unchanged.
- **Rationale**: The constitution mandates automated tests for non-IHM
  components and documented manual validation for IHM rendering while the
  exception is active.
- **Alternatives considered**: introducing automated IHM tests now — out of
  scope; the exception explicitly defers them until a future constitution
  amendment.
