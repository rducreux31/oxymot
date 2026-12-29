# Research: Persistent Discovered-Letters Row

**Date**: 2026-12-29

## Decision: core API shape — `Round.is_discovered(int position)`

Add one public read-only method to `Round`: `is_discovered(position)` returns `true` when the position is `CORRECT_POSITION` in at least one accepted guess, or equals `help_position` when it is non-negative. Out-of-range positions return `false`. No new stored state; the set is derived from existing `guesses` and `help_position`.

**Rationale**: spec FR-011 requires the discovery rule to live in the core library, independently of GTK, so it is verifiable by headless tests. A position-based Boolean query matches the existing style (`is_green_in_any_guess`, `correctly_placed_count`) and is the minimal surface that satisfies the spec. The UI already reads the displayed letter from `round.target` for the help letter (feature 003); discovered letters are identical to the target letter at green positions (spec FR-004), so the same sourcing applies.

**Alternatives considered**: `discovered_letter_at(position)` returning a string (rejected: mixes the discovery rule with letter sourcing, wider API than needed); exposing a `bool[]` property (rejected: mutable array exposure, Vala property constraints, larger surface); computing discovery in `GamePage` from `round.guesses` (rejected: violates constitution I and spec FR-011 — game rules must not live in the IHM).

## Decision: single source of truth for the discovered set

Refactor `correctly_placed_count()` to count positions where `is_discovered(i)` holds, instead of maintaining its own private union array. Keep the private `is_green_in_any_guess(position)` helper for help eligibility in `maybe_reveal_help()`.

**Rationale**: the union rule (green positions + help position) currently exists only inside `correctly_placed_count()`. Reusing `is_discovered` prevents drift between the count and the displayed row. Help eligibility must remain based on green-in-guesses only: `maybe_reveal_help()` early-returns when `help_position != -1`, so both formulations coincide at call time, but the dedicated helper keeps the eligibility semantics explicit (spec 003 FR-008: leftmost position not green in any accepted guess).

**Alternatives considered**: leaving the duplicated union logic in place (rejected: two implementations of the same rule can drift); making help eligibility use `is_discovered` (rejected: obscures the spec-003 eligibility rule).

## Decision: reuse and generalize the existing hint row

The `help_grid` row from feature 003 becomes the discovery row: renamed (`discovery_grid` / `discovery_cells`, `update_discovery_row()`), visible from construction instead of hidden until help, and refreshed after each accepted guess. Each cell shows the target letter with the existing `correct` CSS class when `round.is_discovered(col)` holds, and stays empty otherwise. The refresh is idempotent (letters never removed once shown, because discovery is monotonic).

**Rationale**: the user explicitly asked to reuse the hint line and show it at all times. Discovery is monotonic (a position never stops being green), so a full idempotent refresh after each accepted guess trivially satisfies persistence (spec FR-005).

**Alternatives considered**: a second row dedicated to player-found letters (rejected: user asked for one shared row); pre-filling or locking the input row with discovered letters (rejected: spec FR-008 forbids input in the row and it would interfere with guessing); incremental cell updates instead of full refresh (rejected: more code paths for the same result).

## Decision: uniform visual style, read-only by construction

All discovered cells — player-found and help-revealed — use the same existing `correct` (green) style; no distinct help styling. The row remains a set of non-focusable `Gtk.Label`s; the page-level key controller is unchanged, so keyboard input can only ever reach the current guess row. No new input-blocking code is added.

**Rationale**: the spec records uniform styling as an assumption (no user request for distinction). Read-only behavior already holds mechanically (labels are not editable or focusable; input is handled at page level and routed to the grid), so spec FR-008 is verified by contract and manual IHM validation rather than new code (constitution VII, YAGNI).

**Alternatives considered**: distinct styling for the help letter (rejected for now: no user request; can be revisited without core changes); explicit focus/input guards on the row (rejected: guards against something GTK already prevents).

## Decision: testing and logging scope

Write RED tests first (constitution III): a new unit suite `tests/unit/core/test_discovery.vala` covering the discovery rule, plus one integration test `tests/integration/test_discovery_flow.vala` that plays full rounds through the public API with the real dictionary and checks the discovered set against an independently computed union after each accepted guess (constitution IV, library contract). No automated IHM tests under the temporary constitution exception; rendering is covered by manual scenarios in `quickstart.md`. No new log events: discovery is derived from already-logged activity, and spec FR-012 / constitution V forbid letters or positions in logs.

**Alternatives considered**: unit tests only (rejected: constitution IV requires integration coverage for library contracts); automated IHM tests (deferred by the user-approved 2026-12-29 exception); a `discovery_changed` log event (rejected: would risk logging positions, forbidden by constitution V, and adds nothing).

## Decision: versioning

Application version moves from 1.0.0 to 1.1.0 (MINOR): the feature is additive and backward-compatible; no interface is removed or broken (constitution VI).

**Alternatives considered**: leaving the version unchanged (rejected: user-visible feature addition warrants a MINOR bump); MAJOR bump (rejected: no breaking change).
