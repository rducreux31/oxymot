# Implementation Plan: Game UI Ergonomics

**Branch**: `010-ui-ergonomics` | **Date**: 2026-12-30 | **Spec**: [spec.md](spec.md)

## Summary

Four ergonomics improvements on the existing GTK 4 / libadwaita UI, with no game-logic change: (1) move the definition label on the game page between the discovered-letters row and the guess grid (pure layout reorder in `GamePage`); (2) localize every player-facing string in French and English via a new GTK-free `liboxymot-i18n` catalog library (constitution I: Library-First), with the UI language following the in-app game language selected on the starting page (GSettings `language`), switchable live on the starting page and fixed for the duration of a round; (3) keyboard/visual feedback — destructive styling on the Abandon button, Enter-to-play via focus on the Play button, verified visible focus and logical focus order; (4) accessibility — accessible names/roles/states on all controls and on every guess-grid and discovery-row cell via the GTK 4 `Gtk.Accessible` API. Version bump 1.5.0 → 1.6.0 (MINOR, additive player-visible feature).

## Technical Context

**Language/Version**: Vala (existing toolchain), GLib/GIO/GTK 4.22 / libadwaita 1.9 (verified via pkg-config on the dev machine)
**Primary Dependencies**: existing `liboxymot-dict` (Language enum) and `liboxymot-core` (Settings, Round, RejectReason); NEW `liboxymot-i18n` static library (GLib-only, GTK-free); GTK4/libadwaita declared only in `src/ui/meson.build` as today
**Storage**: no new persisted state — UI language derives from the existing GSettings `language` key (`org.oxymot` schema, unchanged); string catalog is compiled into the binary as Vala source (no runtime data files)
**Testing**: GLib.Test suites via `meson test -C build` (existing pattern). NEW unit tests for `liboxymot-i18n` (TDD, RED first per constitution III) + NEW headless integration test (catalog × Settings language). IHM changes (layout, focus, destructive styling, a11y) validated manually per the active 2026-12-29 constitution exception — scenarios documented in quickstart.md
**Target Platform**: GNOME desktop (unchanged); Snap + Flatpak packaging unchanged
**Project Type**: desktop application (Vala, GTK4/libadwaita), library-first architecture
**Performance Goals**: negligible — catalog lookup is an in-memory switch; no I/O, no runtime data loading
**Constraints**: no game-rule, scoring, timer, dictionary, or logging change (FR-010); logs must never contain the target word or its letters (constitution V) — catalog strings are player-facing only, never logged; core libraries stay GTK-free (constitution I); offline play guaranteed (catalog compiled in); UI language follows the in-app game language, NOT the OS locale (spec FR-005)
**Scale/Scope**: 1 new GTK-free library (~300 lines + tests), 5 UI files modified, ~40 catalog strings × 2 languages, 1 MINOR version bump

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **I. Library-First — PASS**: the translation capability starts as a standalone, self-contained, independently testable GTK-free library (`liboxymot-i18n`), mirroring the existing `liboxymot-dict`/`liboxymot-core` pattern. Game rules remain untouched and GTK-free.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface added; all changes are inside the existing GNOME IHM plus a GTK-free library exercised only by automated tests.
- **III. Test-First for Game Logic (NON-NEGOTIABLE) — PASS (planned)**: no game logic is modified. The new i18n library is a non-IHM component → TDD mandatory: unit tests written first, user-approved, observed RED, then implemented. IHM rendering/navigation changes fall under the 2026-12-29 user-approved exception → documented manual validation in quickstart.md.
- **IV. Integration Testing — PASS (planned)**: NEW headless integration test covers the i18n library contract × Settings language selection (same pattern as `tests/integration/test_settings.vala`); all existing unit/integration suites run as regression to prove game logic is unaffected.
- **V. Observability — PASS**: no new logging, no log format/content change; catalog strings are used only for player display, never written to logs; the target word still appears only at round end (win/loss), never on abandon — unchanged.
- **VI. Versioning — PASS**: additive player-visible feature, no settings schema change → MINOR bump 1.5.0 → 1.6.0. Note: T017 removes `RejectReason.to_message()` from `liboxymot-core`; this is not a breaking change under principle VI because liboxymot-core is an internal build-time library with no external/shipped consumers (only `src/ui/` and tests reference it) — player-facing behavior is unchanged.
- **VII. Simplicity — PASS**: one small catalog library instead of a gettext toolchain (justified in research R-01: runtime language switching from an in-app setting is not achievable with locale-based gettext); layout change is a single moved `append()`; a11y uses the platform API directly, no new dependency.

## Project Structure

### Documentation (this feature)

```text
specs/010-ui-ergonomics/
├── spec.md
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   ├── i18n-catalog.md       # string-ID catalog contract (FR/EN, variables, plurals)
│   └── ui-accessibility.md   # a11y contract: roles/labels/states per widget
└── tasks.md             # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── i18n/                        # NEW — liboxymot-i18n (GTK-free, constitution I)
│   ├── meson.build              # static_library + vapi, same pattern as dict/core
│   ├── string-id.vala           # StringId enum (stable IDs for every player-facing string)
│   └── catalog.vala             # Catalog: lookup(Language, StringId) + format helpers (plurals)
├── dict/                        # UNCHANGED
├── core/                        # UNCHANGED game logic; RejectReason.to_message() usage
│   └── round.vala               #   moves to the catalog (see research R-06)
└── ui/                          # MODIFIED (thin renderer, no logic):
    ├── main.vala                # dialog strings via catalog; CSS: focus visibility check
    ├── starting-page.vala       # catalog strings + live retranslation on language change
    │                            #   + Play button focus on realize (Enter-to-play)
    ├── game-page.vala           # definition append() moved below discovery row;
    │                            #   catalog strings; a11y labels/states on cells;
    │                            #   Abandon button destructive-action class
    ├── confirm-dialog.vala      # catalog strings (destructive/default-cancel already OK)
    └── end-round-dialog.vala    # catalog strings incl. FR/EN plural handling

tests/
├── unit/i18n/                   # NEW — TDD RED-first suites for the catalog
│   ├── meson.build
│   ├── test_catalog.vala        # completeness: every StringId has FR + EN, non-empty
│   ├── test_format.vala         # variable insertion + singular/plural selection
│   └── test_language_switch.vala# lookup follows the requested Language
└── integration/
    └── test_i18n_settings.vala  # NEW — catalog language follows Settings.language

meson.build                      # version 1.5.0 -> 1.6.0; subdir('i18n') added
src/meson.build                   # build order: dict -> i18n -> core -> ui
```

**Structure Decision**: the existing library-first layout is extended with exactly one new GTK-free library (`src/i18n/`, namespace `Oxymot.I18n`, static library + vapi, same meson pattern as `src/dict/`). `liboxymot-i18n` depends only on `liboxymot-dict` (for the `Language` enum); `liboxymot-core` and the UI consume it. No new runtime dependency, no data files, no settings schema change.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: custom GTK-free catalog library instead of gettext, because the UI language is an in-app runtime setting, not the OS locale (R-01); GTK 4 `Gtk.Accessible` `update_property` API for cell/control names, roles and states (R-02); Adwaita `destructive-action` CSS class for Abandon, confirm-dialog destructive/default-cancel already conformant (R-03); Enter-to-play via Play-button focus on page realize, native GTK4 button activation (R-04); definition move = single reordered `append()` (R-05); rejection messages move from `RejectReason.to_message()` to the catalog, enum stays in core (R-06); live retranslation on the starting page via a `retranslate()` pass (R-07); MINOR bump to 1.6.0 (R-08). No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/i18n-catalog.md](contracts/i18n-catalog.md), [contracts/ui-accessibility.md](contracts/ui-accessibility.md), and [quickstart.md](quickstart.md).

### Post-design Constitution Check

- **I. Library-First — PASS**: `liboxymot-i18n` design (data-model.md) is self-contained, GTK-free, independently testable; UI stays a thin consumer.
- **II. IHM-Only — PASS**: unchanged; no player-facing headless interface.
- **III. Test-First — PASS (planned)**: catalog unit tests are specified in data-model.md/contracts and will be written RED-first in tasks; IHM changes covered by manual validation scenarios (quickstart.md) under the active exception.
- **IV. Integration Testing — PASS (planned)**: headless catalog × Settings integration test specified; existing suites as regression.
- **V. Observability — PASS**: catalog strings never logged; no logging changes in the design.
- **VI. Versioning — PASS**: MINOR 1.6.0, no breaking change.
- **VII. Simplicity — PASS**: no gettext toolchain, no new dependencies, no schema change; the only new component is the catalog library required by FR-004…FR-006.

### Design overview

```text
Settings.language (GSettings, unchanged)
        │
        ▼
Oxymot.I18n.Catalog ──< StringId, Language >──► FR/EN string (+ plural/format helpers)
        │
        ├── StartingPage ── retranslate() on languageDropdown change (live)
        ├── GamePage ────── language fixed at construction (round language)
        │                    ├── definition append() moved below discovery row
        │                    ├── Abandon button += "destructive-action"
        │                    └── cells: Gtk.Accessible LABEL/DESCRIPTION updated
        │                        on every refresh (position + state, localized)
        ├── ConfirmDialog ── catalog strings (DESTRUCTIVE confirm + default cancel: kept)
        ├── EndRoundDialog ─ catalog strings incl. attempts plural (FR/EN)
        └── main.vala ────── quit/abandon confirm strings via catalog
```
