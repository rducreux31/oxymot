# Contract: GUI Test Harness

**Date**: 2026-12-30 | **Feature**: 012-gui-tests

This contract defines how the automated GUI suite drives and observes the Oxymot interface. It is the interface between `tests/gui/*` and `src/ui/*`.

## 1. Driving the interface (input side)

Tests MUST drive the UI exclusively through the same signals production input produces:

| User action | Test mechanism |
|-------------|----------------|
| Click a button | `button.clicked()` (Gtk.Button emission) |
| Type a letter / Enter / Backspace on the game page | emit `key-pressed` on the page's `Gtk.EventControllerKey` via `GLib.signal_emit_by_name(controller, "key-pressed", keyval, keycode, state)` |
| Change a dropdown / spin button / checkbox on the starting page | set the widget property (`selected`, `value`, `active`) — the production `notify` handlers persist to Settings |
| Confirm/cancel a dialog | emit the dialog's public signals (`confirmed`, `cancelled`) or click its buttons |
| Close the window (X button) | `window.close()` — flows through the production `close-request` handler |
| Advance the countdown by one second | call the GamePage countdown tick method (research R-05) — the same method the production 1-second `GLib.Timeout` calls |

Tests MUST NOT call private event handlers directly (e.g. `on_key_pressed`, `submit_current`): driving via signals is what makes wiring regressions visible.

## 2. Observing the interface (output side)

Tests assert only on publicly observable widget state:

- `Gtk.Label` texts (attempts indicator, countdown, message area, definition, cell letters, dialog texts).
- CSS classes on cells (`filled`, `correct`, `wrong`, `absent`, `expired`) and buttons (`destructive-action`).
- Widget `visible` flags (abandon button, countdown label).
- Window content identity (which page is set via `window.set_content`) and presented dialogs.
- Accessible `LABEL` properties (feature 010 announcements).
- Settings values after starting-page interactions (via a `Settings` instance on the same in-memory backend).

Tests MUST NOT assert on log output, and MUST NOT read private fields. Expected values are derived from the core libraries' public API (`Round` state, `Catalog` strings) or from the scenario's deterministic inputs — never by reimplementing game rules in the harness (FR-013).

## 3. Environment contract

| Variable | Set by | Value / meaning |
|----------|--------|-----------------|
| `GSETTINGS_BACKEND` | meson `test()` env for every GUI test | `memory` — isolates settings (R-06) |
| `OXYMOT_DEBUG_TARGET` | application-level scenarios only | a curated word matching the scenario's (language, length, difficulty); unset after the scenario (R-04) |
| `GDK_BACKEND` | CI step env | `x11` when running under Xvfb (R-02) |
| `WAYLAND_DISPLAY` | CI step env | unset/empty under Xvfb (R-02) |

Page-level scenarios MUST prefer `Round.with_target` over the env var.

## 4. Build contract

- `src/ui/meson.build` produces `liboxymot-ui` (static library: all UI sources except `main.vala`, plus the gresource bundle) and the `oxymot` executable (links `liboxymot-ui`; `main.vala` contains only `int main()`).
- Each `tests/gui/test_*.vala` is a standalone GLib.Test executable linking `liboxymot-ui` and the core/dict/i18n dependencies, registered with `meson test` via `tests/gui/meson.build` (`subdir('gui')` from `tests/meson.build`).
- `meson test -C build` is the single entry point for all suites, locally and in CI (FR-014).

## 5. CI contract

- `.github/workflows/ci.yml` and `release.yml` install `xvfb` and run the test step as `xvfb-run -a meson test -C build --print-errorlogs` with `GDK_BACKEND=x11`.
- The GUI suite result is reported through the same `meson test` pass/fail as unit and integration suites (FR-009, SC-003).
- A UI regression introduced by a change MUST fail the pipeline and identify the failing scenario via the GLib.Test path in the output (FR-012).

## 6. Robustness contract

- Any wait for an async UI state (e.g. dialog presentation) uses a bounded main-loop pump with a timeout; on timeout the test fails with a message naming the scenario, expected state, and actual state (FR-012).
- No scenario depends on wall-clock delays, animation frames, or window-manager behavior (SC-002).
- Suite runtime target: under 5 minutes for the full `meson test` run (SC-004).
