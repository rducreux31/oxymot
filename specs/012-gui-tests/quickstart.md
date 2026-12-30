# Quickstart Validation Guide: Automated GUI Tests

**Date**: 2026-12-30 | **Feature**: 012-gui-tests

This guide validates the feature end-to-end once implemented. Details are referenced, not duplicated: see [contracts/gui-tests.md](./contracts/gui-tests.md) for the harness contract and [data-model.md](./data-model.md) for seams and isolation rules.

## Prerequisites

- Existing project dependencies: `valac`, `meson >= 0.59` (per root `meson.build`), `ninja`, `libglib2.0-dev`, `libgtk-4-dev`, `libadwaita-1-dev` (same as CI).
- For headless runs: `xvfb` (`sudo apt-get install -y xvfb`).
- A GNOME display for local interactive runs (or use `xvfb-run` locally too).

## Setup

```bash
meson setup build
meson compile -C build
```

## Validation scenarios

### V1 — Constitution amendment is in place (spec US1, SC-005)

1. Open `.specify/memory/constitution.md`.
2. Verify principle III no longer contains the 2026-12-29 temporary exception and requires automated IHM tests.
3. Verify principle IV requires automated IHM coverage (manual scenarios optional supplement).
4. Verify the amendment record exists: date 2026-12-30, approval, migration plan.

**Expected**: all four checks pass.

### V2 — GUI suite runs locally with the standard entry point (spec FR-014, SC-004)

```bash
meson test -C build --print-errorlogs
```

**Expected**: unit, integration, and the new `gui` suites all run and pass; total wall time under 5 minutes; GUI test names appear in the output (e.g. `gui/test_game_page`, `gui/test_app_flow`).

### V3 — GUI suite runs headlessly (spec FR-009, SC-003)

```bash
GDK_BACKEND=x11 WAYLAND_DISPLAY= xvfb-run -a meson test -C build --print-errorlogs
```

**Expected**: identical pass/fail result to V2, with no display available.

### V4 — Coverage of the player journeys (spec FR-003…FR-008, SC-001)

Run the GUI suites verbosely and confirm each journey has at least one scenario:

```bash
meson test -C build --suite gui --verbose   # or list tests via meson test -C build --list
```

Verify presence of scenarios covering: home page controls and persistence; a full round (valid/invalid guesses, discovery row, attempts counter, messages); help reveal; countdown timeout (expired row, frozen input); abandon confirm/cancel; mid-round quit confirmation; win and loss end-of-round dialogs (target + definition revealed); play again / back to start; FR and EN strings.

**Expected**: every journey listed in spec FR-003…FR-008 maps to at least one passing scenario.

### V5 — Determinism (spec SC-002)

```bash
for i in $(seq 1 10); do
  GDK_BACKEND=x11 WAYLAND_DISPLAY= xvfb-run -a meson test -C build --print-errorlogs >/dev/null || echo "RUN $i FAILED"
done
echo "done"
```

**Expected**: no `FAILED` lines; identical results across all 10 runs.

### V6 — Regression detection (spec SC-003)

1. Introduce a deliberate UI regression (e.g. change a label text or remove a CSS class application in `src/ui/game-page.vala`).
2. Rebuild and run `meson test -C build --print-errorlogs`.
3. Revert the regression.

**Expected**: step 2 fails, and the output names the failing GLib.Test scenario path with expected vs actual state; step 3 returns to green.

### V7 — CI integration (spec FR-009, SC-003)

1. Push the feature branch (or open a PR).
2. Observe the GitHub Actions run: the install step includes `xvfb`; the test step runs under `xvfb-run -a` with `GDK_BACKEND=x11`.

**Expected**: the pipeline runs the GUI suite headlessly and reports its result together with the existing suites; a deliberately broken UI change (V6) fails the pipeline.

### V8 — Existing suites unaffected (constitution VI)

**Expected**: `meson test -C build` shows the pre-existing unit and integration suites passing unchanged; the application still builds and runs normally (`./build/src/ui/oxymot` launches the starting page).

## Reference

- Harness driving/observation rules: [contracts/gui-tests.md](./contracts/gui-tests.md)
- Seams and isolation rules: [data-model.md](./data-model.md)
- Technical decisions: [research.md](./research.md)
