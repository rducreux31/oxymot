# Implementation Plan: Automated GUI Tests

**Branch**: `012-gui-tests` | **Date**: 2026-12-30 | **Spec**: [spec.md](./spec.md)

## Summary

Add an automated GUI test suite for the Oxymot GTK4/libadwaita interface, covering all player flows (home page, settings selection, full rounds, help, timer, abandon/quit confirmations, end-of-round dialogs, FR/EN strings), runnable both locally and headlessly in the existing GitHub Actions CI. The approach: in-process UI tests that link the UI code as a static library, drive widgets via signal emission, and assert on observable widget state — executed under Xvfb in CI. The feature also amends the constitution (principles III/IV) to lift the 2026-12-29 temporary exception that deferred automated IHM tests.

## Technical Context

**Language/Version**: Vala (valac, as pinned by CI), C11; GLib/GIO/GTK4/libadwaita-1

**Primary Dependencies**: gtk4, libadwaita-1, glib-2.0, gobject-2.0, gio-2.0 (existing); Xvfb (new, CI only); meson >= 0.59 test wiring (existing)

**Storage**: GSettings (existing `org.oxymot` schema); tests isolate via the in-memory GSettings backend (`GSETTINGS_BACKEND=memory`) and `Settings.reset_all()`

**Testing**: GLib.Test standalone executables registered via `meson test` (existing pattern in `tests/unit`, `tests/integration`); new `tests/gui/` suite; headless execution via `xvfb-run -a` with `GDK_BACKEND=x11` in CI

**Target Platform**: GNOME desktop (Linux); CI: ubuntu-latest GitHub Actions

**Project Type**: desktop-app (GTK4/libadwaita) with GTK-free core libraries

**Performance Goals**: full GUI suite completes in under 5 minutes locally and in CI (spec SC-004); 10 consecutive runs with zero flaky failures (SC-002)

**Constraints**:
- Game rules MUST stay in the GTK-free core (constitution I); the GUI harness drives the interface, never reimplements rules (spec FR-013).
- No player-facing non-GUI interface may be introduced (constitution II); test seams are test-only, not player interfaces.
- Logs MUST NOT contain target words, letters, or guesses (constitution V) — including in test runs.
- Test determinism: no wall-clock waiting for the 60-second countdown; randomized target selection must be controllable (spec FR-010).

**Scale/Scope**: ~1,700 LOC of UI+core; 5 UI source files; new `tests/gui/` suite with ~5 test executables; 2 CI workflow files touched; 1 constitution file amended.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Result |
|-----------|------|--------|
| I. Library-First | UI code must be independently testable; game rules stay GTK-free | PASS — UI extracted to a static library linked by tests; core untouched (research R-03) |
| II. IHM-Only Game Interface | No CLI/player-facing headless mode added | PASS — test harness drives the IHM in-process; explicitly not a player interface (constitution II allows libraries exercised by automated tests) |
| III. Test-First | TDD for new components; IHM exception must be lifted by amendment | PASS — story 1 amends the constitution first; new seams (countdown tick, UI static lib) get RED tests first |
| IV. Integration Testing | IHM rendering/navigation coverage required | PASS — the GUI suite IS the required IHM integration coverage once the amendment lands |
| V. Observability | No target word/letters/guesses in logs | PASS — tests reuse `OXYMOT_DEBUG_TARGET` / `Round.with_target`; existing log events never record the target; GUI tests assert on widgets, not logs |
| VI. Versioning | Breaking changes need MAJOR bump | PASS — no breaking change: additive tests + internal refactor (MINOR bump, 1.6.0 → 1.7.0) |
| VII. Simplicity | Minimal seams, YAGNI | PASS — no new test framework; reuses GLib.Test, meson, existing env-var seam; smallest possible UI refactor (research R-03, R-05) |

No violations; Complexity Tracking not needed.

## Project Structure

### Documentation (this feature)

```text
specs/012-gui-tests/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/
│   └── gui-tests.md     # Phase 1 output: harness contract (driving/observation/env)
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── core/                     # unchanged (GTK-free libraries)
├── dict/                     # unchanged
├── i18n/                     # unchanged
└── ui/
    ├── application.vala      # NEW: OxymotApplication moved here from main.vala (R-03)
    ├── main.vala             # reduced to int main() only (R-03)
    ├── starting-page.vala    # unchanged
    ├── game-page.vala        # + countdown tick seam (R-05)
    ├── end-round-dialog.vala # unchanged
    ├── confirm-dialog.vala   # unchanged
    └── meson.build           # builds liboxymot-ui static lib + oxymot executable (R-03)

tests/
├── unit/                     # unchanged
├── integration/              # unchanged
├── gui/                      # NEW (R-09)
│   ├── meson.build
│   ├── test_starting_page.vala
│   ├── test_game_page.vala
│   ├── test_dialogs.vala
│   ├── test_app_flow.vala
│   └── test_i18n_ui.vala
└── meson.build               # + subdir('gui')

.specify/memory/
└── constitution.md           # AMENDED (R-08): principles III/IV + workflow + amendment record

.github/workflows/
├── ci.yml                    # + xvfb install, xvfb-run test step (R-02)
└── release.yml               # same test-step change (R-02)
```

**Structure Decision**: Single project (desktop app). The UI layer becomes a static library (`liboxymot-ui`) so GUI test executables link the real production widgets in-process; `main.vala` keeps only the entry point. New `tests/gui/` mirrors the existing `tests/unit` + `tests/integration` layout and GLib.Test conventions.

## Phase 0 → Research

See [research.md](./research.md) — all technical unknowns resolved (R-01 … R-11).

## Phase 1 → Design & Contracts

- [data-model.md](./data-model.md) — test-suite entities, testability seams, isolation rules
- [contracts/gui-tests.md](./contracts/gui-tests.md) — harness contract: how tests drive and observe the UI, environment variables, CI contract
- [quickstart.md](./quickstart.md) — runnable validation guide (local + CI)

## Constitution Check (post-design re-evaluation)

| Principle | Result |
|-----------|--------|
| I. Library-First | PASS — `liboxymot-ui` static lib is self-contained and independently testable; core/dict/i18n untouched |
| II. IHM-Only | PASS — no player-facing interface added; `OXYMOT_DEBUG_TARGET` and `Round.with_target` already exist and are test-only seams, not player interfaces |
| III. Test-First | PASS — amendment is story 1 / first task; all new seams specified with RED-first acceptance scenarios |
| IV. Integration Testing | PASS — `tests/gui/test_app_flow.vala` covers inter-module navigation (app shell ↔ pages ↔ dialogs ↔ core Round) |
| V. Observability | PASS — contracts/gui-tests.md forbids asserting on or producing logs containing target material; debug-target env var path emits only existing sanitized events |
| VI. Versioning | PASS — MINOR bump (1.7.0); no public library API removed or changed (`Round.with_target` reused as-is) |
| VII. Simplicity | PASS — no new dependencies beyond Xvfb (CI-only); no new framework; seams limited to one tick method + one file move |
