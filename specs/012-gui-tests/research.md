# Research: Automated GUI Tests

**Date**: 2026-12-30

## Decision R-01: in-process UI tests, not out-of-process UI automation

GUI tests link the production UI code into standalone GLib.Test executables, instantiate the real widgets (StartingPage, GamePage, dialogs, OxymotApplication), drive them by emitting the same signals user input produces (button `clicked`, key-controller `key-pressed`, window `close-request`), and assert on observable widget state (label texts, CSS classes, visibility, window content).

**Rationale**: the project's existing test style is standalone GLib.Test executables wired through `meson test` (tests/unit, tests/integration). In-process tests reuse that style exactly, are deterministic (no IPC, no window-manager involvement, no coordinate math), and directly satisfy constitution I (the UI becomes an independently testable library). Out-of-process automation would test the same code through a brittle intermediary.

**Alternatives considered**: AT-SPI/dogtail driving the running app binary (rejected: heavy new dependencies, flaky across accessibility-tree changes, slow); xdotool/xte synthetic X11 input (rejected: X11-only, coordinate- and focus-dependent, inherently flaky — violates spec SC-002); screenshot-based comparison (rejected: pixel flakiness, no semantic assertions).

## Decision R-02: headless execution via Xvfb in CI, real display locally

CI installs `xvfb` and runs the whole `meson test -C build --print-errorlogs` step under `xvfb-run -a` with `GDK_BACKEND=x11` (and `WAYLAND_DISPLAY` unset). Locally, developers run `meson test -C build` on their normal GNOME display; the same executables also work under `xvfb-run` locally. GUI test executables are registered in meson with `GSETTINGS_BACKEND=memory` in their test environment.

**Rationale**: xvfb-run + GDK_BACKEND=x11 is the widely adopted, reliable way to run GTK4 tests on headless Linux CI (verified against current practice for GitHub Actions ubuntu-latest). Running the entire `meson test` under one `xvfb-run` avoids per-test wrapper complexity; non-GUI tests are unaffected by the virtual display. GDK's newer "headless" backend is not relied upon because its availability depends on the GTK version on the runner, while Xvfb works with the GTK4 already installed by CI.

**Alternatives considered**: `GDK_BACKEND=headless` (rejected: version-dependent availability on ubuntu-latest runners); Broadway backend (rejected: requires a broadwayd daemon per run, more moving parts than Xvfb); Weston headless compositor (rejected: heavier dependency than Xvfb for no benefit); CI-only special-casing that skips GUI tests when no display exists (rejected: spec FR-009 requires CI execution, and silent skipping would hide regressions).

## Decision R-03: extract the UI as a static library; move OxymotApplication out of main.vala

`src/ui/meson.build` builds a `liboxymot-ui` static library from the UI sources (starting-page, game-page, end-round-dialog, confirm-dialog, and a new `application.vala` holding `OxymotApplication` moved verbatim from `main.vala`, plus the gresource bundle). The `oxymot` executable links this library and keeps only `int main()` in `main.vala`. GUI test executables link `liboxymot-ui` the same way.

**Rationale**: today the UI sources compile only into the `oxymot` executable, so no test can reuse them. A static library is the minimal meson-native mechanism to share the exact production widget code with tests — no code duplication, no behavior change, and it structurally enforces constitution I for the UI layer. Moving `OxymotApplication` to its own file is required because `main.vala` contains `int main()`, which would collide with the test executables' own `main()`.

**Alternatives considered**: compiling the UI sources separately into each test executable (rejected: duplicates build wiring and risks test/app drift); turning the UI into an installed shared library (rejected: overkill — nothing external links it, constitution VII); refactoring navigation out of OxymotApplication into a separate controller class (rejected: bigger refactor than needed; the application class is directly instantiable in tests under Xvfb — `register()` then `activate()`).

## Decision R-04: reuse existing determinism seams for the target word

Page-level tests construct `GamePage` with a `Round` built via the existing test-only `Round.with_target` constructor (deterministic target, already validated against the curated dictionary). Application-level tests (which let the app construct its own Round) set the existing `OXYMOT_DEBUG_TARGET` environment variable before `activate()`. No new core API is added.

**Rationale**: both seams already exist in `src/core/round.vala` and are explicitly documented as test-only, not player interfaces (constitution II compliant). Reusing them keeps the core untouched (constitution I/VII) and satisfies spec FR-010 (randomized elements controllable).

**Alternatives considered**: adding a target-injection parameter to `OxymotApplication` (rejected: new production API surface for a need the env var already covers); seeding the RNG (rejected: `pick_target` randomness is not currently seedable, and changing core randomness for tests would violate the core-untouched constraint).

## Decision R-05: countdown testability via a directly callable tick, not an injectable clock

`GamePage`'s per-second countdown logic (currently the private `on_tick` callback body) is extracted into a single method that advances the countdown by one second and performs the timeout transition at zero. The production `GLib.Timeout.add(1000, …)` wiring calls this method; GUI tests call it directly N times to simulate N seconds — no wall-clock waiting, no main-loop timing dependence.

**Rationale**: spec FR-010/SC-002 demand determinism; waiting 60 real seconds per timeout scenario (or racing a 1-second GLib timeout against the main loop) would be slow and flaky. A single callable tick is the smallest possible seam (constitution VII): one method extraction, no new class, no interface, no core change. The rule itself (timeout consumes the attempt) already lives in the GTK-free core (`Round.expire_current_attempt()`), so only the wall-clock measurement needed a seam — consistent with the feature-005 research decision.

**Alternatives considered**: injectable clock/ticker interface into GamePage (rejected: new abstraction and mutable time state for one caller — constitution VII); constructor parameters for tick interval/attempt seconds with real short timeouts (rejected: still main-loop-timing-dependent and flaky); testing timeouts only at core level (rejected: spec FR-005 requires the UI countdown behavior — label updates, expired-row styling, frozen partial input — to be covered by GUI tests).

## Decision R-06: settings isolation via in-memory GSettings backend

Every GUI test executable runs with `GSETTINGS_BACKEND=memory` (set in its meson `test()` environment) and calls `Settings.reset_all()` in its fixture setup, so no test reads or writes the developer's real preferences and tests cannot influence each other through persisted state.

**Rationale**: `Settings` already exposes `reset_all()` "used by tests to isolate cases that share the in-memory GSettings backend" — the mechanism exists and is proven in tests/integration. Spec FR-011 (test isolation) is satisfied with zero new code.

**Alternatives considered**: a temporary XDG_CONFIG_HOME per test (rejected: more moving parts than the memory backend); mocking Settings (rejected: tests must exercise the real settings contract, constitution IV).

## Decision R-07: keyboard input driven by emitting the key controller's signal

GamePage keyboard tests emit `key-pressed` on the page's `Gtk.EventControllerKey` (via `GLib.signal_emit_by_name` with keyval/keycode/state), which invokes the exact production handler `on_key_pressed`. Buttons are driven via `Gtk.Button.clicked()` emission; dialogs via their public signals (`confirmed`, `play_again`, …); window close via `window.close()`.

**Rationale**: signal emission exercises the real production wiring (controller → handler → round → widget updates) rather than calling private methods directly, so the tests would catch regressions in the wiring itself. It requires no production code change.

**Alternatives considered**: calling private handlers directly (rejected: would not catch wiring regressions and requires widening visibility); synthesizing GdkEvents through the GTK input pipeline (rejected: substantially more complex and backend-dependent for no added coverage).

## Decision R-08: constitution amendment content

Amend `.specify/memory/constitution.md` as follows:
- **Principle III**: delete the "Temporary exception approved 2026-12-29" paragraph; state that automated IHM tests are required and follow the same Test-First discipline as other components.
- **Principle IV**: replace "Until automated IHM tests are reintroduced, IHM rendering and navigation MUST be covered by documented manual validation scenarios" with a requirement that IHM rendering and navigation be covered by the automated GUI suite; manual validation scenarios become an optional supplement.
- **Development Workflow and Migration**: update the corresponding sentences; record the amendment per Governance: date 2026-12-30, approved by the project owner (user, explicit request "ajouter des tests de l'interface graphique" + confirmed choice "Amend now"), migration plan: (a) existing manual validation scenarios in previous specs' quickstart.md files are retained as supplementary documentation, not deleted; (b) from this feature onward, IHM changes require automated GUI coverage; (c) the 012 GUI suite is the initial required coverage.

**Rationale**: the constitution's own exception clause states automated IHM testing resumes only via "a future constitution amendment", and Governance requires documentation, approval, and a migration plan. The user explicitly approved amending now (clarification answer, 2026-12-30).

**Alternatives considered**: leaving the exception in place and treating the GUI suite as an informal extra (rejected: the user explicitly chose to amend; a spec that contradicts the constitution would fail the plan gate); rewriting the whole constitution (rejected: out of scope, constitution VII).

## Decision R-09: GUI suite organization — five executables under tests/gui/

- `test_starting_page.vala` — home page: language/difficulty/length/help controls, persistence on change, Play/Quit signals, FR/EN labels (spec FR-003, FR-008).
- `test_game_page.vala` — game page: zone order, grid input via key events, rejections and messages, discovery row, definition placement, attempts label, countdown ticks incl. timeout (expired styling, frozen input), help reveal, abandon-button visibility (spec FR-004, FR-005, FR-010).
- `test_dialogs.vala` — ConfirmDialog and EndRoundDialog: texts in both languages, button signals, target/definition revealed at round end, never on abandon (spec FR-006, FR-007, FR-008).
- `test_app_flow.vala` — OxymotApplication navigation: starting page → round → end-round dialog → play again / back to start; abandon confirmation flow (confirm returns to starting page, cancel changes nothing); mid-round quit confirmation (window close intercepted, target never revealed); quit from starting page immediate (spec FR-003…FR-007 end-to-end).
- `test_i18n_ui.vala` — cross-cutting FR/EN string assertions for all pages and dialogs (spec FR-008).

Each is a standalone GLib.Test executable registered in `tests/gui/meson.build` with `GSETTINGS_BACKEND=memory`, wired via `subdir('gui')` in `tests/meson.build`, following the exact conventions of tests/unit and tests/integration.

**Rationale**: mirrors the existing suite-per-area layout; each executable is independently runnable (spec stories independently testable); app-flow tests are separated from widget tests so navigation regressions are distinguishable from rendering regressions.

**Alternatives considered**: one single GUI test executable (rejected: a single failure blocks the whole suite's output and slows the edit-run cycle); per-widget-file mirroring without an app-flow suite (rejected: spec requires end-to-end navigation coverage, which only the application shell provides).

## Decision R-10: CI workflow changes

In `.github/workflows/ci.yml` and `release.yml`: add `xvfb` to the apt install step; change the test step to `xvfb-run -a meson test -C build --print-errorlogs` with step env `GDK_BACKEND: x11` and `WAYLAND_DISPLAY: ""`. No other workflow changes.

**Rationale**: minimal diff to the existing pipeline (feature 006); the whole suite runs under one virtual display; GUI tests report through the same `meson test` result as unit/integration tests (spec FR-009, SC-003).

**Alternatives considered**: a separate CI job for GUI tests (rejected: doubles setup time and splits the pass/fail signal; spec wants one reported result); installing a full GNOME session (rejected: far heavier than Xvfb).

## Decision R-11: versioning

MINOR bump 1.6.0 → 1.7.0 (new automated GUI test capability + internal UI build refactor; no breaking change to any public library API or player-facing behavior).

**Rationale**: constitution VI — additive change, no removed behavior; `Round.with_target` and `OXYMOT_DEBUG_TARGET` are reused unchanged.
