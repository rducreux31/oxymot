# Implementation Plan: App Icon & Home Page Logo

**Branch**: `007-app-icon-home-logo` | **Date**: 2026-12-29 | **Spec**: [spec.md](spec.md)

## Summary

Wire the existing artwork (`assets/oxymot-icon.svg/.png`, `assets/oxymot-logo.svg/.png` — currently unused) into the application. The app icon is installed into the desktop icon theme under the application ID (`org.oxymot.App`) together with a new desktop entry, and set explicitly as the window icon; the game logo is bundled into the existing GResource and displayed at the top of the `StartingPage` via a `Gtk.Picture`, replacing the plain "OXYMOT" text title (which is kept as fallback). No game logic, no settings, no new library. Version bump 1.2.0 → 1.3.0 (MINOR, additive).

## Technical Context

**Language/Version**: Vala with the project's existing Meson toolchain (project version 1.2.0 → 1.3.0)
**Primary Dependencies**: GLib/GObject/Gio (core, GTK-free), GTK4/libadwaita (UI only), existing Oxymot core/dict libraries; **no new dependency** (no image tooling: artwork ships pre-rendered SVG + PNG)
**Storage**: N/A — no persisted state, no settings schema change; artwork ships as installed files (icon theme, desktop entry) and inside the bundled GResource (logo)
**Testing**: GLib Test framework — all existing unit/integration suites run as regression; **no new automated tests** (pure IHM + packaging change, covered by the user-approved temporary exception on automated IHM tests); manual IHM validation scenarios documented in quickstart.md
**Target Platform**: GNOME desktop; Snap (core24, gnome extension) and Flatpak (org.gnome.Platform 51) packaging
**Project Type**: Desktop application with core/dictionary libraries and GTK UI
**Performance Goals**: Negligible — one additional bundled PNG (logo) loaded once at page construction; icon resolved by the desktop icon theme
**Constraints**: No CLI target or contract; core libraries stay GTK-free; no target/guess/position data in logs; existing artwork masters must be reused, with only a pre-resized 512×512 raster derivative added for Flatpak and no build-time image tooling; logo must scale down without distortion and must not push controls off-screen at the minimum window size (520×720 default)
**Scale/Scope**: 2 modified Vala files (`main.vala`, `starting-page.vala`), 1 modified build file (`data/meson.build`), 1 modified resource manifest (`data/oxymot.gresource.xml`), 1 new desktop-entry template (`data/org.oxymot.App.desktop.in`) generating the installed entry through `configure_file`, root `meson.build` + `snap/snapcraft.yaml` version bump; no new test files

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design — see bottom of this file.*

- **I. Library-First — PASS**: no game rules are involved; the feature touches only the UI layer, packaging, and bundled resources. Core/dict libraries remain untouched and GTK-free.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface is added.
- **III. Test-First for Game Logic — PASS**: no game logic, library contract, or settings component changes, so the TDD obligation is not triggered. IHM rendering changes fall under the 2026-12-29 user-approved exception: manual validation scenarios are documented in quickstart.md and must not be claimed unless performed.
- **IV. Integration Testing — PASS**: all existing integration suites run as regression (they exercise untouched libraries); IHM rendering is covered by the documented manual scenarios in quickstart.md.
- **V. Observability — PASS**: no new log events are required; the fallback path (logo unavailable) is directly visible to the player. No target, letter, position, or guess data is involved.
- **VI. Versioning — PASS**: additive, backward-compatible; version moves 1.2.0 → 1.3.0 (MINOR) in root `meson.build` and `snap/snapcraft.yaml`.
- **VII. Simplicity — PASS**: reuses existing artwork and the existing GResource mechanism; no new dependencies, tools, libraries, or build targets. The desktop entry is required by FR-002 (launcher presence), not optional polish.

## Project Structure

### Documentation (this feature)

```text
specs/007-app-icon-home-logo/
├── spec.md
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   └── ui.md            # Phase 1 output
└── tasks.md             # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
data/
├── org.oxymot.App.desktop.in  # NEW — launcher template; configure_file generates the installed entry with absolute Exec
├── oxymot.gresource.xml       # + logo PNG bundled under /org/oxymot/images/
└── meson.build                # + icon install (hicolor), desktop entry generation/install,
                               #   build-time GSettings schema compilation/install
                               #   + post-install icon/desktop caches;
                               #   assets/ as 2nd resource source_dir
src/
├── core/                      # unchanged
├── dict/                      # unchanged
└── ui/
    ├── main.vala              # + window.set_icon_name("org.oxymot.App")
    └── starting-page.vala     # + Gtk.Picture logo (explicit resource lookup/decode),
                               #   text title as fallback on lookup/decoding error
assets/                        # existing masters + oxymot-icon-512.png derivative for Flatpak
meson.build                    # version 1.2.0 → 1.3.0
snap/snapcraft.yaml            # version '1.2.0' → '1.3.0'
packaging/flatpak/             # unchanged (picks up desktop file + icon via meson prefix)
tests/                         # unchanged; all suites run as regression
```

**Structure Decision**: existing layout is reused unchanged; the feature touches two UI files, the data build files, adds one desktop-entry template, and bumps the version in two files. No new library, module, or build target type.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: icon installed under the application ID in the hicolor theme (scalable SVG + pre-resized 512×512 PNG derivative, no build-time image tooling) with a generated desktop entry containing an absolute `Exec` path and explicit `set_icon_name` on the window; logo bundled as PNG (not SVG) in the existing GResource and displayed via `Gtk.Picture` with `can_shrink`/`CONTAIN`; explicit resource lookup and texture decoding make loading failures catchable, with the text title kept as fallback; MINOR version bump to 1.3.0; no new automated tests (IHM exception), existing suites as regression. No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/ui.md](contracts/ui.md), and [quickstart.md](quickstart.md). Design introduces no persisted entities: two artwork resources (icon, logo) with defined delivery channels (icon theme + desktop entry for the icon; GResource + `StartingPage` for the logo) and a fallback rule.

## Constitution Check — Post-Design Re-evaluation

- **I. Library-First — PASS**: confirmed, no library changes in the design.
- **II. IHM-Only — PASS**: confirmed.
- **III. Test-First — PASS**: confirmed; no game-logic component touched, IHM exception applies with manual scenarios documented.
- **IV. Integration Testing — PASS**: regression suites unchanged; manual IHM scenarios cover the new rendering.
- **V. Observability — PASS**: no new events; nothing sensitive logged.
- **VI. Versioning — PASS**: MINOR bump 1.3.0 recorded in plan and quickstart.
- **VII. Simplicity — PASS**: design adds exactly one desktop file and one resource entry; no new mechanisms beyond standard GNOME packaging conventions.

All gates pass. Ready for `/speckit-tasks`.
