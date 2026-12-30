# Data Model: Automated GUI Tests

**Date**: 2026-12-30 | **Spec**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md)

This feature adds no player-facing data. The "entities" below are test-infrastructure concepts and the testability seams they rely on.

## Entities

### GuiTestScenario

A single automated journey through the interface.

- **Fields**: name (GLib.Test path, e.g. `/gui/game-page/timeout-freezes-row`), fixture state (language, difficulty, word length, help enabled, deterministic target), actions (ordered signal emissions), expected observations (widget state assertions).
- **Rules**: every scenario is independent (FR-011); every wait on a UI state uses a bounded timeout (FR-012); scenarios never assert on log content (constitution V).

### TestHarness (per-executable fixture)

The in-process rig inside each `tests/gui/test_*.vala` executable.

- **Responsibilities**: initialize GTK (`Gtk.init` / `Adw.init`), create an in-memory settings context, construct the widget or application under test, provide helpers to emit input signals and to pump the GLib main loop a bounded number of iterations when a scenario genuinely needs async delivery (e.g. dialog presentation).
- **Rules**: no game logic may be reimplemented in the harness (FR-013) — expected values come from the core libraries' public API (`Round`, `Catalog`) or from the scenario's deterministic inputs.

### UiTestSuite (meson test registration)

One standalone GLib.Test executable per area (see research R-09).

- **Fields**: name, sources, link targets (`liboxymot-ui`, core/dict/i18n deps, resources), test environment (`GSETTINGS_BACKEND=memory`).
- **Rules**: registered via `meson test` so the standard `meson test -C build` entry point runs everything (FR-014); suite must pass 10 consecutive runs identically (SC-002).

## Testability Seams (existing + new)

| Seam | Location | Status | Purpose |
|------|----------|--------|---------|
| `Round.with_target(...)` | `src/core/round.vala` | existing | deterministic target for page-level tests (R-04) |
| `OXYMOT_DEBUG_TARGET` env var | `src/core/round.vala` | existing | deterministic target when the app constructs its own Round (R-04) |
| `Settings.reset_all()` | `src/core/settings.vala` | existing | isolation between scenarios (R-06) |
| `GSETTINGS_BACKEND=memory` | meson test env | existing mechanism | no real user settings touched (R-06) |
| Countdown tick method | `src/ui/game-page.vala` | **new (R-05)** | advance the 60-second countdown one second per call; production timeout wiring calls the same method; tests call it directly |
| `liboxymot-ui` static library | `src/ui/meson.build` | **new (R-03)** | links production widgets into test executables |
| `OxymotApplication` in `application.vala` | `src/ui/` | **new file (R-03)** | movable, linkable app shell (main.vala keeps only `int main`) |

## Isolation Rules

1. Each test executable runs with `GSETTINGS_BACKEND=memory`; fixture setup calls `Settings.reset_all()`.
2. `OXYMOT_DEBUG_TARGET` is set per-scenario (application-level tests) and unset afterwards; page-level tests prefer `Round.with_target` and never touch the env var.
3. Each scenario constructs fresh widgets/application instances; no state is shared between scenarios except the immutable bundled dictionaries.
4. Timers: production `GLib.Timeout` sources are removed on widget destroy (existing behavior); scenarios that use the tick seam never rely on wall-clock time.

## State Transitions Covered by the Suite

The GUI suite asserts the UI rendering of these existing core transitions (no new transitions introduced):

- Round start → game page displayed with empty grid, definition, countdown at full budget.
- Accepted guess → row colored, discovery row updated, attempts label incremented, countdown reset.
- Rejected guess (wrong length / not in dictionary / invalid characters) → message shown, grid/counter/countdown unchanged.
- Countdown tick × 60 → attempt expired: row frozen with `expired` style, partial input kept, next row active; on last attempt → loss → end-round dialog.
- Help trigger (3 attempts remaining, eligibility rules) → help letter appears in discovery row.
- Win / loss → end-round dialog reveals target + definition; play again / back to start / quit actions.
- Abandon (confirmed) → starting page, target never revealed; abandon (cancelled) → round unchanged.
- Mid-round window close → quit confirmation dialog; confirm → app exits; cancel → round unchanged.
