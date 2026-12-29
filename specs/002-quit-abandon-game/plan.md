> **Historical notice — CLI withdrawn (2026-12-29):** Any CLI interface, command, or scenario below is withdrawn and must not be implemented, built, or run. Oxymot is IHM-only under constitution 2.0.0; use automated headless library/settings tests and IHM validation instead.

# Implementation Plan: Quit Game Anytime & Abandon Current Round

**Branch**: `002-quit-abandon-game` | **Date**: 2026-12-29 | **Spec**: [spec.md](./spec.md)

## Summary

Add two player-requested escape hatches to the existing Oxymot game (feature 001): (1) a visible Quit control on every screen — starting page, game page, end-of-round dialog — with the window close button as an equivalent path, exiting the application from anywhere; (2) an Abandon control during a round that ends the round as **abandoned** (new `RoundStatus.ABANDONED`, neither win nor loss, target word kept hidden) and returns to the starting page. Per user-confirmed decisions, quitting mid-round and abandoning both require a confirmation dialog (cancel leaves everything unchanged); quitting from the starting page or the end-of-round dialog is immediate. Per the constitution, the abandon state transition lives in `liboxymot-core` (`Round.abandon()`), the GTK app stays a thin renderer, and the new library capability is exposed headlessly through a new `oxymot-cli round` command (constitution II).

## Technical Context

**Language/Version**: Vala 0.56 — unchanged from feature 001 (research 001 R-03); no new toolchain unknowns.

**Primary Dependencies**: GLib/Gio (core, GTK-free); GTK 4 + libadwaita 1 (UI only) — `Adw.AlertDialog` reused for all confirmation dialogs, same component as the existing `EndRoundDialog`. Meson >= 0.59 + Ninja. **No new dependencies.**

**Storage**: Unchanged — GSettings (`org.oxymot`) and GResource dictionaries. **No round/session persistence**: quitting mid-round discards the round; next launch lands on the starting page (spec assumption, research R-08).

**Testing**: GLib.Test via `meson test` — unit tests for the `Round.abandon()` state machine in `tests/unit/core/test_round.vala`; integration tests for the headless round flow and the new CLI `round` command contract; GUI scenarios in quickstart.md. TDD red-green-refactor mandated (constitution III).

**Target Platform**: GNOME desktop on Linux (GTK 4 / libadwaita 1); distributed as **Flatpak** and **Snap** — unchanged.

**Project Type**: desktop-app + CLI tool (library test/debug interface per constitution II) — unchanged.

**Performance Goals**: Quit/Abandon controls respond immediately (perceived < 100 ms); confirmation dialog appears without noticeable delay; no impact on guess evaluation (< 50 ms, unchanged from feature 001).

**Constraints**: offline-capable; core libraries remain GTK-free (constitution I); no player-identifiable data in logs — the target word is never logged, including on abandon (FR-011 aligns with the existing privacy rule); the window close button mid-round MUST follow the same confirmation rule as the Quit control (FR-005, FR-010).

**Scale/Scope**: single-player; 3 existing screens each gain quit/abandon affordances; 1 new `RoundStatus` value; 1 new `Round` method; 1 new CLI command; 1 new small UI file (reusable confirmation dialog); version MINOR bump 0.1.0 → 0.2.0 (research R-07).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Result |
|-----------|------|--------|
| I. Library-First | New game logic (abandon transition) in a self-contained, GTK-free, independently testable library | **PASS** — `Round.abandon()` + `RoundStatus.ABANDONED` live in `liboxymot-core` (`src/core/round.vala`); the UI only renders state and forwards requests |
| II. CLI Interface | New library functionality exposed via CLI; text in/out; JSON + human-readable | **PASS** — new `oxymot-cli round` command drives a scripted round (guesses + optional abandon) and reports status; contract in `contracts/cli.md` |
| III. Test-First (NON-NEGOTIABLE) | TDD red-green-refactor enforced | **PASS** — tasks.md will order unit + integration tests before implementation for each component |
| IV. Integration Testing | Integration tests for contract changes and inter-module communication | **PASS** — CLI contract tests for `round`; headless round-flow integration tests covering abandon; GUI scenarios mapped to spec acceptance scenarios |
| V. Observability | Structured logging required | **PASS** — `round_end` structured event gains status `ABANDONED`; new `app_quit` event with `ROUND_ACTIVE` field; target word never logged |
| VI. Versioning & Breaking Changes | MAJOR.MINOR.BUILD; breaking changes require MAJOR | **PASS** — additive change only (new enum value, new method, new CLI command, new UI controls); no existing behavior modified → MINOR bump 0.1.0 → 0.2.0 (research R-07) |
| VII. Simplicity | Start simple, YAGNI, complexity justified | **PASS** — no new library, no persistence, no new dependency; reuses the `Adw.AlertDialog` pattern and existing navigation; the single new UI file is justified by reuse across two confirmation flows |
| Technology Constraints | Vala; GNOME; Snap + Flatpak | **PASS** — stack unchanged; packaging manifests untouched except the version string (Snap) |

**Gate result**: PASS — no violations, no complexity justifications required.

## Project Structure

### Documentation (this feature)

```text
specs/002-quit-abandon-game/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output — 8 decisions (R-01…R-08), all unknowns resolved
├── data-model.md        # Phase 1 output — Round status extension + abandon transition
├── quickstart.md        # Phase 1 output — CLI + GUI validation scenarios
├── contracts/           # Phase 1 output — deltas against feature 001 contracts
│   ├── ui.md            # Quit/Abandon controls, confirmation dialogs, navigation
│   └── cli.md           # New `oxymot-cli round` command
├── checklists/
│   └── requirements.md
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

Feature 002 modifies the existing feature-001 layout; only touched/added files are listed:

```text
oxymot2/
├── meson.build                      # version 0.1.0 → 0.2.0 (MINOR, constitution VI)
├── packaging/snap/snapcraft.yaml    # version: '0.1.0' → '0.2.0' (keep in sync)
├── src/
│   ├── core/
│   │   ├── round.vala               # + RoundStatus.ABANDONED; + Round.abandon() (FR-007, FR-009)
│   │   └── logging.vala             # + log_app_quit(); round_end status "ABANDONED"
│   ├── cli/
│   │   └── main.vala                # + round command; VERSION → 0.2.0 (constitution II)
│   └── ui/
│       ├── main.vala                # + current_round tracking; close-request confirmation;
│       │                            #   quit/abandon orchestration (FR-004, FR-005, FR-010)
│       ├── starting-page.vala       # + Quit button (FR-001)
│       ├── game-page.vala           # + Abandon + Quit buttons; request signals (FR-002, FR-006)
│       ├── end-round-dialog.vala    # + Quit response (FR-003)
│       └── confirm-dialog.vala      # NEW — reusable Adw.AlertDialog confirmation (FR-010)
├── tests/
│   ├── unit/core/test_round.vala    # + abandon state-machine tests (TDD first)
│   └── integration/
│       ├── test_game_flow.vala      # + abandon flow scenarios (US-2.x)
│       └── test_cli.vala            # + round command contract tests
└── specs/002-quit-abandon-game/     # this feature's documentation
```

**Structure Decision**: No new subprojects — feature 002 extends the existing Meson subprojects (`src/core`, `src/cli`, `src/ui`; `src/dict` untouched). One new file (`confirm-dialog.vala`) is added because the same confirmation pattern serves two flows (quit mid-round via window close-request, abandon) and mirrors the existing per-component file convention (`end-round-dialog.vala`). Tests extend the existing suites rather than creating new ones.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

No violations. Table intentionally left empty.

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| — | — | — |

## Phase Outputs

- **Phase 0 (research)**: [research.md](./research.md) — 8 decisions recorded (R-01 … R-08), all unknowns resolved.
- **Phase 1 (design)**: [data-model.md](./data-model.md), [contracts/](./contracts/) (ui.md, cli.md), [quickstart.md](./quickstart.md).
- **Post-design Constitution Check**: re-evaluated below.

## Post-Design Constitution Check (re-evaluation)

| Principle | Post-design result |
|-----------|-------------------|
| I. Library-First | **PASS** — data-model assigns the abandon transition to `liboxymot-core`; the UI holds no game rules (confirmation dialogs are pure UI concerns) |
| II. CLI Interface | **PASS** — `contracts/cli.md` defines the `round` command with text/JSON schemas and exit codes |
| III. Test-First | **PASS** — quickstart.md defines runnable CLI + integration scenarios; tasks.md will order tests before implementation |
| IV. Integration Testing | **PASS** — contracts define integration test targets (CLI `round` contract, headless abandon flow) |
| V. Observability | **PASS** — logging points identified in data-model (`round_end` ABANDONED, `app_quit`); privacy rule preserved (target never logged) |
| VI. Versioning | **PASS** — MINOR bump documented (meson.build, CLI VERSION, snapcraft.yaml); additive contract changes only |
| VII. Simplicity | **PASS** — design adds exactly one small UI file and one CLI command; no other new components |
| Technology Constraints | **PASS** — contracts and structure remain Vala/GNOME/Snap/Flatpak only |

**Post-design gate result**: PASS. Ready for `/speckit-tasks`.
