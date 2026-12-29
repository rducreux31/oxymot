# Implementation Plan: Optional Help Reveal

**Branch**: `003-help-reveal-letter` | **Date**: 2026-12-29 | **Spec**: [spec.md](spec.md)

## Summary

Add an opt-in, starting-page-only help preference captured by each round. After the fifth accepted guess, if the round is still active and strictly fewer than half of distinct positions are green, reveal the leftmost eligible letter in a dedicated IHM hint row. Remove the existing CLI completely and make the IHM the only player interface.

## Technical Context

**Language/Version**: Vala with the project's existing Meson toolchain
**Primary Dependencies**: GLib/GObject, GTK, GSettings, the existing Oxymot core and dictionary libraries
**Storage**: Existing GSettings schema; add a Boolean `help-enabled` key defaulting to `false`
**Testing**: GLib Test framework; headless core/unit and integration tests; no new automated IHM tests under the temporary constitution exception
**Target Platform**: GNOME desktop, Snap and Flatpak packaging
**Project Type**: Desktop application with core/dictionary libraries and GTK UI
**Performance Goals**: Help evaluation is negligible relative to existing guess scoring; no new asynchronous work
**Constraints**: No CLI target or contract; no target/guess/position data in logs; option captured at round construction; strict distinct-position threshold; one leftmost reveal per round
**Scale/Scope**: One preference, one round hint position, one hint row, one metadata-only log event

## Constitution Check

*GATE: Must pass before Phase 0 research and again after Phase 1 design.*

- **I. Library-First — PASS**: trigger/count/selection remain in the core `Round`; GTK only renders state.
- **II. IHM-Only Game Interface — PASS after migration**: delete CLI source, target, tests, and active contracts; no replacement headless player interface.
- **III. Test-First for Game Logic — PASS**: write core/settings tests and observe RED before implementation. Automated IHM tests are temporarily deferred by the 2026-12-29 user-approved exception; manual IHM validation is documented and must not be claimed unless performed.
- **IV. Integration Testing — PASS**: retain real-dictionary integration and settings-schema tests; no CLI integration test remains.
- **V. Observability — PASS**: `help_revealed` logs only attempts used and word length. UI display rules are distinct from log privacy.
- **VI. Versioning — PASS**: CLI removal is breaking; application version moves from 0.2.0 to 1.0.0 (MAJOR).
- **VII. Simplicity — PASS**: one Boolean preference, one integer position, one dedicated hint row; no general revealed-position set or input pre-fill mechanism.

## Project Structure

### Documentation (this feature)

```text
specs/003-help-reveal-letter/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── ui.md
└── tasks.md
```

### Source Code (repository root)

```text
src/
├── core/       # Round, scoring, settings, logging
├── dict/       # Dictionary and language
└── ui/         # Application, StartingPage, GamePage, EndRoundDialog

tests/
├── unit/core/
└── integration/
```

**Structure Decision**: no `src/cli/`; core logic remains independently testable without creating a player-facing CLI.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: strict inequality with no rounding; distinct positions; leftmost eligible position; position-based duplicate-letter eligibility; option snapshot at construction; dedicated hint row; test-only deterministic target constructor; metadata-only logging; complete CLI removal; temporary manual-IHM validation exception.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/ui.md](contracts/ui.md), and [quickstart.md](quickstart.md).

### Core behavior

After scoring an accepted guess and applying win/loss transitions, evaluate:

```text
help_enabled
&& status == IN_PROGRESS
&& attempts_used == MAX_ATTEMPTS - 3
&& help_position == -1
&& 2 * correctly_placed_count() < word_length
```

`MAX_ATTEMPTS` is 8, so the only trigger point is five accepted guesses. Rejected guesses do not advance it. A winning fifth guess wins first and reveals nothing. After a reveal, later guesses never change `help_position`.

### Settings and navigation

`StartingPage` owns the only checkbox. It initializes from persisted settings, defaults to false, and writes changes through the existing settings facade. `OxymotApplication.start_round()` passes the current value into `Round`; the round stores it privately. `GamePage` exposes no help-setting control.

### IHM contract

`GamePage` creates a hidden row directly above the grid. Once `help_position >= 0`, it shows exactly one letter at that position with the existing correct-letter styling; all other hint cells remain empty. The row persists and does not alter input, scoring, navigation, or guess history. `EndRoundDialog` retains its existing behavior: complete target shown for a loss only, hidden for abandon; player moves remain in the grid.

### Test strategy

1. Add deterministic core tests and settings/integration tests; run them and capture the expected compile/runtime RED before implementation.
2. Implement core trigger/count/selection and settings, then UI wiring.
3. Run all headless suites and manual IHM scenarios from quickstart.md when a display is available. Do not claim manual IHM, Flatpak, or Snap validation unless actually executed.

## Complexity Tracking

No constitution violation or additional complexity justification is required. The temporary automated-IHM-test exception is explicitly recorded in constitution 2.0.0 rather than hidden in the plan.
