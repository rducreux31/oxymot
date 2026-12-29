> **Historical notice — CLI withdrawn (2026-12-29):** All CLI scenarios and commands below are withdrawn and must not be run. Use only the IHM scenarios, automated headless tests, and `specs/003-help-reveal-letter/quickstart.md` for current validation.

# Quickstart & Validation Guide: Quit Game Anytime & Abandon Current Round

**Date**: 2026-12-29
**Feature**: `002-quit-abandon-game`
**Purpose**: Runnable validation scenarios proving the feature works end-to-end. References [contracts/](./contracts/) and [data-model.md](./data-model.md) instead of duplicating them. Scenario numbering **continues feature 001** ([quickstart](../001-oxymot-game/quickstart.md)): CLI scenarios SC-G…, GUI scenarios G-14…. No implementation code lives here — that belongs to `tasks.md` and the implementation phase.

## Prerequisites

Same toolchain as feature 001 (Meson >= 0.59, Ninja, Vala 0.56, GTK 4 dev, libadwaita 1 dev, GLib dev — see [feature 001 quickstart](../001-oxymot-game/quickstart.md) → Prerequisites). Feature 001 must be built and its test suite green before starting this feature.

## Build & test

```bash
meson setup build          # first time only; otherwise: meson setup --reconfigure build
meson compile -C build
meson test -C build          # unit + integration suites (GLib.Test)
```

Expected: all feature-001 tests still pass (no regressions), plus the new unit tests for `Round.abandon()` (guard outside IN_PROGRESS, transition to ABANDONED, no attempt consumed, submit-after-abandon rejected) and the new integration tests for the `round` CLI command and the headless abandon flow.

## CLI validation scenarios

Binary: `./build/src/cli/oxymot-cli`. Full schema and exit codes: [contracts/cli.md](./contracts/cli.md).

### SC-G: Round status report, no guesses

```bash
./build/src/cli/oxymot-cli round --lang fr --length 7
```

Expected: `status: IN_PROGRESS`, `attempts: 0/8`, exit 0.

### SC-H: Abandon after accepted guesses (FR-007; US-2.1 headless)

```bash
./build/src/cli/oxymot-cli round --lang fr --length 7 --guess ABRICOT --guess BALLAST --abandon
```

Expected: both guesses reported `accepted` (both words are verified present in `fr.txt`); `abandon: accepted`; `status: ABANDONED`; `attempts: 2/8`; exit 0. **The target word appears nowhere in the output** (FR-011).

### SC-I: Rejected guesses consume no attempt + JSON schema (regression FR-011/FR-014)

```bash
./build/src/cli/oxymot-cli round --lang fr --length 7 --guess ZZZ --guess QWRTZUI --abandon --format json
```

Expected: valid JSON (check with `python3 -m json.tool`); both guesses `"accepted": false` with reasons `wrong_length` / `not_in_dictionary`; `"attempts_used": 0`; `"status": "ABANDONED"`; exit 0.

### SC-J: Abandon guard after round end (FR-009)

```bash
./build/src/cli/oxymot-cli round --lang fr --length 7 \
  --guess ABRICOT --guess BALLAST --guess TABLEAU --guess FROMAGE \
  --guess SOUHAIT --guess REPONSE --guess GAGNANT --guess PERDANT \
  --abandon
```

Expected: all 8 words are verified present in `fr.txt` and exactly 7 letters long, so all 8 guesses are accepted and end the round (`WON` if one was the target, otherwise `LOST`); the abandon line reports `rejected (round_not_in_progress)`; final `status` is `WON` or `LOST`, **never** `ABANDONED`; exit 0.

### SC-K: Usage errors (contract robustness)

```bash
./build/src/cli/oxymot-cli round --lang de --length 7; echo "exit=$?"     # exit=1
./build/src/cli/oxymot-cli round --lang fr --length 12; echo "exit=$?"    # exit=1
./build/src/cli/oxymot-cli round --lang fr; echo "exit=$?"                # exit=1
```

Expected: error on stderr, documented exit codes, nothing on stdout.

## GUI validation scenarios

Run: `GSETTINGS_SCHEMA_DIR=build/data ./build/src/ui/oxymot`. Full UI contract: [contracts/ui.md](./contracts/ui.md). Each scenario maps to a spec acceptance scenario:

| # | Steps | Expected | Spec ref |
|---|-------|----------|----------|
| G-14 | StartingPage → Quit | App exits immediately; no dialog | US-1.1, FR-001 |
| G-15 | Mid-round → Quit → Cancel | ConfirmDialog shown; cancel leaves grid, current input, and attempts unchanged; round continues | US-1.2, FR-010 |
| G-16 | Mid-round → Quit → Confirm | App exits | US-1.2, FR-004 |
| G-17 | Mid-round → window close button (X) | Same ConfirmDialog as G-15/G-16 (equivalence of quit paths) | US-1.4, FR-005 |
| G-18 | Mid-round → Abandon → Cancel | ConfirmDialog shown; cancel leaves everything unchanged | US-2.1, FR-010 |
| G-19 | Mid-round → Abandon → Confirm | StartingPage shown; the target word is revealed nowhere; settings are changeable | US-2.1, US-2.3, FR-008, FR-011 |
| G-20 | After G-19 → Play | Fresh grid, new target, current settings | US-2.2 |
| G-21 | End-of-round dialog → Quit | App exits immediately; no confirmation; no Abandon control present on the dialog | US-1.3, US-2.4, FR-003, FR-009 |
| G-22 | Start a round → immediately Abandon → Confirm | Works with zero guesses; StartingPage shown | Edge case, FR-006 |
| G-23 | Mid-round → window X → Cancel, then keep playing | Round fully playable afterwards; win/loss flow unchanged (feature 001 regression) | FR-005, feature 001 US-1 |

## Packaging validation (constitution Technology Constraints)

Rebuild both packages (version 0.2.0) and re-run G-14…G-23 plus a feature-001 smoke subset (G-3, G-8, G-9):

```bash
# Flatpak
flatpak-builder --user --install --force-clean build-flatpak packaging/flatpak/org.oxymot.json
flatpak run org.oxymot

# Snap
cd packaging/snap && snapcraft pack --use-lxd
sudo snap install --dangerous ./oxymot_*.snap
```

Expected: both packages build, install, launch offline; quit/abandon behave identically inside both sandboxes.

## Definition of done for this feature

- [ ] `meson test -C build` fully green (feature 001 + new tests)
- [ ] SC-G…SC-K produce the documented outputs and exit codes
- [ ] G-14…G-23 pass on the desktop build
- [ ] G-14…G-23 pass on both Flatpak and Snap builds
- [ ] Success criteria SC-001…SC-004 from [spec.md](./spec.md) verified
- [ ] Version reports `0.2.0` (`oxymot-cli version`, root `meson.build`, `packaging/snap/snapcraft.yaml`)
