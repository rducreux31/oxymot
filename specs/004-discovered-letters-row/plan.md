# Implementation Plan: Persistent Discovered-Letters Row

**Branch**: `004-discovered-letters-row` | **Date**: 2026-12-29 | **Spec**: [spec.md](spec.md)

## Summary

Turn the existing (initially hidden) help-hint row above the guess grid into an always-visible, read-only **discovery row**: it shows each correctly placed letter as soon as the player finds it, accumulates them for the rest of the round, and displays the feature-003 help letter in the same row. The discovery rule is exposed by the core `Round` library as `is_discovered(position)` (derived from accepted guesses plus `help_position`, no new stored state); `GamePage` becomes a thin renderer of that query. Version bump 1.0.0 → 1.1.0 (MINOR, additive).

## Technical Context

**Language/Version**: Vala with the project's existing Meson toolchain
**Primary Dependencies**: GLib/GObject, GTK, the existing Oxymot core and dictionary libraries (no new dependency)
**Storage**: N/A — no new persisted state, no settings schema change
**Testing**: GLib Test framework; new headless unit suite `test_discovery` and integration test `test_discovery_flow`; no new automated IHM tests under the temporary constitution exception
**Target Platform**: GNOME desktop, Snap and Flatpak packaging
**Project Type**: Desktop application with core/dictionary libraries and GTK UI
**Performance Goals**: Negligible — one derived Boolean query per cell per accepted guess (N ≤ 10 cells, ≤ 8 guesses)
**Constraints**: No CLI target or contract; no target/guess/position data in logs; discovery rule must live in the core library (spec FR-011); row read-only and always visible; discovery monotonic within a round
**Scale/Scope**: One new public core method, one refactor of `correctly_placed_count()`, one UI row behavior change, two new test files

## Constitution Check

*GATE: Must pass before Phase 0 research and again after Phase 1 design.*

- **I. Library-First — PASS**: the discovery rule is a public `Round` query in `liboxymot-core`; GTK only renders it. Game rules remain independent of the interface.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface is added; test-only deterministic constructors remain library facilities.
- **III. Test-First for Game Logic — PASS**: `test_discovery` and `test_discovery_flow` are written, user-approved, and observed RED before implementation. Automated IHM tests remain deferred by the 2026-12-29 user-approved exception; manual IHM validation is documented in quickstart.md and must not be claimed unless performed.
- **IV. Integration Testing — PASS**: `test_discovery_flow` exercises the public round contract end-to-end with the real dictionary; all existing integration suites run as regression.
- **V. Observability — PASS**: no new log events; discovery is derived from already-logged activity. Existing logs never contain target letters, positions, or guesses.
- **VI. Versioning — PASS**: additive, backward-compatible feature; application version moves from 1.0.0 to 1.1.0 (MINOR). No breaking change.
- **VII. Simplicity — PASS**: one derived query, one refactor reusing it, one reused UI row; no new stored state, no new settings, no new log events, no new input-guard code (read-only already holds mechanically).

## Project Structure

### Documentation (this feature)

```text
specs/004-discovered-letters-row/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── ui.md
└── tasks.md                 # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── core/
│   └── round.vala           # + is_discovered(); correctly_placed_count() refactor
├── dict/                    # unchanged
└── ui/
    └── game-page.vala       # help row → always-visible read-only discovery row

tests/
├── unit/core/
│   ├── test_discovery.vala  # new (RED first)
│   └── meson.build          # register test_discovery
└── integration/
    ├── test_discovery_flow.vala  # new (RED first)
    └── meson.build              # register test_discovery_flow
```

**Structure Decision**: existing layout is reused unchanged; the feature touches exactly two source files and adds two test files. No new library, module, or build target type.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: core API shape (`Round.is_discovered(int)`, position-based, out-of-range → false); single source of truth via `correctly_placed_count()` refactor while help eligibility stays guess-based; reuse and generalization of the feature-003 hint row (renamed, always visible, idempotent refresh); uniform `correct` styling and read-only by construction (no new guard code); test scope (new unit + integration suites, no automated IHM tests, no new log events); MINOR version bump to 1.1.0. No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/ui.md](contracts/ui.md), and [quickstart.md](quickstart.md).

### Core behavior

```text
is_discovered(p) = p in [0, word_length - 1]
                   && (exists accepted guess g: g.evaluations[p] == CORRECT_POSITION
                       || p == help_position when help_position >= 0)
```

- Derived from existing `guesses` and `help_position`; no new stored field; monotonic within a round.
- `correctly_placed_count()` re-implemented as the count of discovered positions (behavior unchanged; spec-003 thresholds preserved).
- `maybe_reveal_help()` keeps its private guess-based eligibility helper (leftmost position never green in an accepted guess); unchanged semantics.
- Rejected guesses never alter the discovered set; a winning guess discovers all positions.

### IHM contract

`GamePage` reuses the feature-003 row (renamed `discovery_grid` / `discovery_cells`): visible from construction with empty cells; after each accepted guess, `update_discovery_row()` refreshes every cell from `round.is_discovered(col)` — target letter + existing `correct` style when discovered, empty otherwise. The help letter appears in this same row with the same style; no separate hint row exists. The row is non-focusable labels; the page-level key controller is unchanged, so input only reaches the current guess row. End-of-round behavior (loss reveal, abandon hidden, win message) is unchanged.

### Test strategy

1. Write `test_discovery` (unit) and `test_discovery_flow` (integration) and run them to capture the expected compile/runtime RED before implementation (constitution III).
2. Implement `Round.is_discovered()` + `correctly_placed_count()` refactor, then the `GamePage` row changes.
3. Run all headless suites (new + regression) and the manual IHM scenarios from quickstart.md when a display is available. Do not claim manual IHM or packaging validation unless actually executed.

## Complexity Tracking

No constitution violation or additional complexity justification is required. The temporary automated-IHM-test exception is explicitly recorded in constitution 2.0.0 rather than hidden in the plan.
