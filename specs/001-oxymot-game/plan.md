> **Historical notice — CLI withdrawn (2026-12-29):** Any CLI interface, command, or scenario below is withdrawn and must not be implemented, built, or run. Oxymot is IHM-only under constitution 2.0.0; use automated headless library/settings tests and IHM validation instead.

# Implementation Plan: Multilingual Oxymot Game

**Branch**: `001-oxymot-game` | **Date**: 2026-12-29 | **Spec**: [spec.md](./spec.md)

## Summary

Build a single-player, offline GNOME desktop game (Vala / GTK 4 / libadwaita) implementing the Oxymot word-guessing rules from the spec: 7–10 letter target words, 8 attempts, green/orange/red per-letter feedback with the standard Wordle repeated-letter rule, French + English dictionaries bundled offline, accent-normalized A–Z input, and settings (language, word length) on a starting page. Per the constitution, all game logic lives in two independent, GTK-free libraries (`liboxymot-core`, `liboxymot-dict`) exposed through a `oxymot-cli` text interface for headless testing and debugging; the GTK app is a thin consumer of these libraries.

## Technical Context

**Language/Version**: Vala 0.56 (0.56.17 LTS / 0.56.19 stable) — resolved in research R-03

**Primary Dependencies**: GLib/Gio (bundled with Vala); GTK 4 + libadwaita 1 (UI only); Meson >= 0.59 + Ninja (build). Core libraries have **zero GTK dependencies**.

**Storage**: Read-only bundled dictionaries via GResource (`data/dictionaries/{fr,en}.txt`); user preferences via GSettings (`org.oxymot` schema, dconf backend). No database, no network.

**Testing**: GLib.Test framework — unit tests per library, integration tests via `oxymot-cli` and GResource loading; `meson test` runner. TDD red-green-refactor mandated (constitution III).

**Target Platform**: GNOME desktop on Linux (GTK 4 / libadwaita 1); distributed as **Flatpak** and **Snap** (constitution Technology Constraints).

**Project Type**: desktop-app + CLI tool (library test/debug interface per constitution II)

**Performance Goals**: guess evaluation < 50 ms (actual: O(n), n ≤ 10); dictionary load < 500 ms at startup; UI responsive at 60 fps; color feedback visible immediately after validation.

**Constraints**: offline-capable (all data bundled); input restricted to A–Z with accent normalization (FR-013); dictionaries MPL 2.0 (FR) / Unlicense (EN) with attribution notices shipped; memory < 150 MB typical.

**Scale/Scope**: single-player; 2 languages (FR, EN); word lengths 7–10; 8 attempts per round; tens of thousands of words per language after filtering; 3 UI screens (starting page, game page, end-of-round dialog).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Result |
|-----------|------|--------|
| I. Library-First | All game logic in self-contained, independently testable, documented libraries | **PASS** — `liboxymot-core` (scoring, round state) and `liboxymot-dict` (normalization, validation, selection) are GTK-free Vala libraries with their own tests and docs |
| II. CLI Interface | Every library exposes functionality via CLI; text in/out; JSON + human-readable | **PASS** — `oxymot-cli` exposes both libraries via args → stdout (JSON + text), errors → stderr, documented in `contracts/cli.md`. Note: for this desktop app the CLI is the library test/debug interface; the GTK UI is the primary player interface |
| III. Test-First (NON-NEGOTIABLE) | TDD red-green-refactor enforced | **PASS** — GLib.Test per library; tasks.md will order tests before implementation for each component |
| IV. Integration Testing | Integration tests for contracts, shared schemas, inter-module communication | **PASS** — integration tests planned for dictionary loading (GResource), CLI contract, and full round flow |
| V. Observability | Structured logging required | **PASS** — GLib structured logging (`g_log_structured`) in core services (round start/end, dictionary load, guess evaluation) |
| VI. Versioning & Breaking Changes | MAJOR.MINOR.BUILD format | **PASS** — project version declared in `meson.build` as MAJOR.MINOR.BUILD; dictionary format versioned (see `contracts/dictionary-format.md`) |
| VII. Simplicity | Start simple, YAGNI, complexity justified | **PASS** — single repo, 2 libraries + 1 CLI + 1 UI app; no network, accounts, or extra languages beyond FR/EN at launch |
| Technology Constraints | Vala; GNOME; Snap + Flatpak | **PASS** — Vala/GTK4/libadwaita stack; both packaging manifests planned from day one (research R-10) |

**Gate result**: PASS — no violations, no complexity justifications required.

## Project Structure

### Documentation (this feature)

```text
specs/001-oxymot-game/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output — all unknowns resolved
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   ├── cli.md
│   ├── dictionary-format.md
│   ├── ui.md
│   └── settings.md
├── checklists/
│   └── requirements.md
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
oxymot2/
├── meson.build                  # Project definition, version MAJOR.MINOR.BUILD
├── src/
│   ├── core/                    # liboxymot-core — GTK-free game logic library
│   │   ├── meson.build
│   │   ├── word.vala            # Word entity (normalized letters, length)
│   │   ├── scoring.vala         # Two-pass evaluation (FR-004, FR-015)
│   │   └── round.vala           # Round state machine (8 attempts, win/loss)
│   ├── dict/                    # liboxymot-dict — GTK-free dictionary library
│   │   ├── meson.build
│   │   ├── normalize.vala       # NFD accent stripping + uppercase (FR-013)
│   │   ├── dictionary.vala      # Load, validate (FR-011), pick target (FR-010)
│   │   └── language.vala        # Language enum + OS-locale default (FR-007)
│   ├── cli/                     # oxymot-cli — library CLI interface (constitution II)
│   │   ├── meson.build
│   │   └── main.vala            # evaluate / validate / pick commands
│   └── ui/                      # oxymot — GTK 4 / libadwaita application
│       ├── meson.build
│       ├── main.vala            # Application entry, GSettings init
│       ├── starting-page.vala   # Settings + play (FR-001, FR-008)
│       ├── game-page.vala       # Grid, keyboard input, color feedback
│       └── end-round-dialog.vala # Win/loss, word reveal, replay (FR-006, FR-012)
├── data/
│   ├── dictionaries/
│   │   ├── fr.txt               # MPL 2.0 — Dicollecte-derived, normalized
│   │   ├── en.txt               # Unlicense — dwyl/english-words-derived
│   │   └── NOTICE.md            # Attribution and license notices
│   ├── oxymot.gresource.xml      # Bundles dictionaries + UI assets
│   └── org.oxymot.gschema.xml    # language, word-length keys
├── tests/
│   ├── unit/
│   │   ├── core/                # scoring + round state tests (TDD)
│   │   └── dict/                # normalization + validation tests (TDD)
│   └── integration/             # GResource loading, CLI contract, round flow
├── packaging/
│   ├── snap/snapcraft.yaml
│   └── flatpak/org.oxymot.json
└── specs/                       # Spec Kit documentation (this feature)
```

**Structure Decision**: Single repository, Option 1 (single project) extended into four Meson subprojects: two GTK-free libraries (`src/core`, `src/dict`), one CLI (`src/cli`), one GTK app (`src/ui`). This satisfies constitution principles I (library-first) and II (CLI interface) while keeping the GNOME app thin. Tests mirror the library split (`tests/unit/core`, `tests/unit/dict`) plus `tests/integration` for cross-module contracts (principle IV).

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

No violations. Table intentionally left empty.

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| — | — | — |

## Phase Outputs

- **Phase 0 (research)**: [research.md](./research.md) — 11 decisions recorded (R-01 … R-11), all unknowns resolved.
- **Phase 1 (design)**: [data-model.md](./data-model.md), [contracts/](./contracts/), [quickstart.md](./quickstart.md).
- **Post-design Constitution Check**: re-evaluated below.

## Post-Design Constitution Check (re-evaluation)

| Principle | Post-design result |
|-----------|-------------------|
| I. Library-First | **PASS** — data-model assigns all logic to `liboxymot-core` / `liboxymot-dict`; UI holds no game rules |
| II. CLI Interface | **PASS** — `contracts/cli.md` defines full text/JSON schemas for both libraries |
| III. Test-First | **PASS** — quickstart.md defines runnable test scenarios per library before UI scenarios |
| IV. Integration Testing | **PASS** — contracts define integration test targets (dictionary format, CLI, settings schema) |
| V. Observability | **PASS** — logging points identified in data-model (round lifecycle, dictionary load) |
| VI. Versioning | **PASS** — dictionary format carries a format version; app version in meson.build |
| VII. Simplicity | **PASS** — design adds no components beyond the 4 planned subprojects |
| Technology Constraints | **PASS** — contracts and structure remain Vala/GNOME/Snap/Flatpak only |

**Post-design gate result**: PASS. Ready for `/speckit-tasks`.
