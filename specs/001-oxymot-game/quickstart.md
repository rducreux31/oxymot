> **Historical notice — CLI withdrawn (2026-12-29):** All CLI scenarios and commands below are withdrawn and must not be run. Use only the IHM scenarios, automated headless tests, and `specs/003-help-reveal-letter/quickstart.md` for current validation.

# Quickstart & Validation Guide: Multilingual Oxymot Game

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Purpose**: Runnable validation scenarios proving the feature works end-to-end. References [contracts/](./contracts/) and [data-model.md](./data-model.md) instead of duplicating them. No implementation code lives here — that belongs to `tasks.md` and the implementation phase.

## Prerequisites

| Tool | Minimum version | Purpose |
|------|-----------------|---------|
| Meson | >= 0.59 | Build system |
| Ninja | any recent | Build backend |
| Vala (`valac`) | 0.56 | Compiler |
| GTK 4 dev packages | 4.x | UI toolkit (`libgtk-4-dev`) |
| libadwaita dev packages | 1.x | GNOME UI (`libadwaita-1-dev`) |
| GLib dev packages | 2.7x | Core library (`libglib2.0-dev`) |

Debian/Ubuntu install:

```bash
sudo apt install meson ninja-build valac libgtk-4-dev libadwaita-1-dev libglib2.0-dev
```

Dictionary preparation (one-time, maintainer task — see `contracts/dictionary-format.md` for the pipeline): generate `data/dictionaries/fr.txt` and `en.txt` from the Dicollecte and dwyl/english-words sources. Until this is done, only `evaluate` scenarios (dictionary-independent) can run.

## Build & test

```bash
meson setup build
meson compile -C build
meson test -C build          # unit + integration suites (GLib.Test)
```

Expected: all unit tests for `liboxymot-core` (scoring, round state machine) and `liboxymot-dict` (normalization, validation, selection) pass, then integration tests (GResource loading, CLI contract, settings schema).

## CLI validation scenarios

Binary: `./build/src/cli/oxymot-cli`. Full schemas and exit codes: [contracts/cli.md](./contracts/cli.md).

### SC-A: Scoring — basic feedback (FR-004)

```bash
./build/src/cli/oxymot-cli evaluate --target BALLAST --guess TABULAR
```

Expected (per the two-pass rule, [data-model.md](./data-model.md) → LetterState):

```text
T:WRONG_POSITION
A:CORRECT_POSITION
B:WRONG_POSITION
U:ABSENT
L:WRONG_POSITION
A:WRONG_POSITION
R:ABSENT
```

### SC-B: Scoring — repeated letters (FR-015)

```bash
./build/src/cli/oxymot-cli evaluate --target BALLAST --guess LLLLLLL
```

Expected: positions 2 and 3 `CORRECT_POSITION` (the two L's in BALLAST, matched once each); all other positions `ABSENT` — demonstrates "each target letter matched at most once".

### SC-C: Scoring — win detection input (US-1.3 precursor)

```bash
./build/src/cli/oxymot-cli evaluate --target ABRICOT --guess ABRICOT --format json
```

Expected: all 7 evaluations `correct_position`; exit code 0; valid JSON on stdout.

### SC-D: Scoring — length mismatch rejected (FR-014 precursor)

```bash
./build/src/cli/oxymot-cli evaluate --target ABRICOT --guess ABRICOTS; echo "exit=$?"
```

Expected: error on stderr, `exit=1`, nothing on stdout.

### SC-E: Dictionary validation (FR-011, FR-013)

```bash
./build/src/cli/oxymot-cli validate --lang fr --word ABRICOT --length 7    # exit=0, "valid"
./build/src/cli/oxymot-cli validate --lang fr --word ZZZZXQ --length 6      # exit=3 (wrong length)
./build/src/cli/oxymot-cli validate --lang fr --word QWRTZUI --length 7     # exit=2 (not in dictionary)
./build/src/cli/oxymot-cli validate --lang fr --word ÉLÉPHANT --length 8    # exit=0 — normalized to ELEPHANT
```

Expected: exit codes and reasons exactly per [contracts/cli.md](./contracts/cli.md); the accented input validates **after normalization** (FR-013).

### SC-F: Random target pick (FR-010)

```bash
./build/src/cli/oxymot-cli pick --lang en --length 8
./build/src/cli/oxymot-cli pick --lang fr --length 10
```

Expected: a single uppercase A–Z word of exactly the requested length; run twice → both words exist in the corresponding dictionary file (cross-check with `grep -x <word> data/dictionaries/en.txt`).

## GUI validation scenarios

Run: `./build/src/ui/oxymot`. Full UI contract: [contracts/ui.md](./contracts/ui.md). Each scenario maps to a spec acceptance scenario:

| # | Steps | Expected | Spec ref |
|---|-------|----------|----------|
| G-1 | Launch with locale `fr_FR`, fresh profile | StartingPage shows **Français** selected | US-2.1, FR-007 |
| G-2 | Launch with locale `de_DE`, fresh profile | StartingPage shows **English** (fallback) | US-2.1, FR-007 |
| G-3 | Select length 9 → Play | GamePage grid = 8 rows × 9 columns; `Attempt 1/8` | US-1.1, FR-002 |
| G-4 | Type a valid word → Enter | Letters colored green/orange/red per scoring | US-1.2, FR-004 |
| G-5 | Type a non-dictionary word → Enter | Message `not in dictionary`; grid + counter unchanged | US-1.5, FR-011 |
| G-6 | Type a short word → Enter | Message `wrong length`; grid + counter unchanged | US-1.6, FR-014 |
| G-7 | Type digits/symbols | Keys ignored; only A–Z appear | FR-013 |
| G-8 | Guess the target word | Win dialog with attempts used | US-1.3, FR-006 |
| G-9 | Fail 8 times | Loss dialog **reveals target word** | US-1.4, FR-006 |
| G-10 | During a round, look for settings | No settings reachable | US-2.4, FR-008 |
| G-11 | End dialog → Play again | Fresh grid, new target, same settings | US-3.1, FR-012 |
| G-12 | Change language on StartingPage → Play | New round's words come from the new language | US-2.2, SC-005 |
| G-13 | Restart app after changing settings | Settings persisted (GSettings) | contracts/settings.md §4 |

## Packaging validation (constitution Technology Constraints)

```bash
# Flatpak
flatpak-builder --user --install --force-clean build-flatpak packaging/flatpak/org.oxymot.json
flatpak run org.oxymot

# Snap
snapcraft pack --use-lxd   # from packaging/snap/
sudo snap install --dangerous ./oxymot_*.snap
```

Expected: both packages build, install, launch offline, and pass scenarios G-1…G-13 identically (bundled dictionaries via GResource work inside both sandboxes).

## Definition of done for this feature

- [ ] `meson test -C build` fully green (unit + integration)
- [ ] SC-A…SC-F produce the documented outputs and exit codes
- [ ] G-1…G-13 pass on the desktop build
- [ ] G-1…G-13 pass on both Flatpak and Snap builds
- [ ] Success criteria SC-001…SC-005 from [spec.md](./spec.md) verified
