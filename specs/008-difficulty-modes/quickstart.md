# Quickstart Validation Guide: Difficulty Modes & Curated Dictionary

**Date**: 2026-12-30
**Feature**: `008-difficulty-modes`
**Purpose**: runnable scenarios that prove the feature works end-to-end. Details live in [data-model.md](data-model.md) and [contracts/](contracts/); this guide only references them.

## Prerequisites

- Existing Oxymot build environment (Meson, Vala, GTK4/libadwaita) — see repo README.
- The new curated data files generated and validated (see below).
- GSettings schema recompiled after the schema change (existing `post_install` step; for a dev build, recompile `data/org.oxymot.gschema.xml` into the build schema dir as done for previous features).

## 1. Data validation (SC-002, SC-003)

```bash
# Build + validate the curated dictionaries (format v2)
python3 scripts/prepare-curated.py --strict --lang fr --out data/dictionaries/fr-curated.txt
python3 scripts/prepare-curated.py --strict --lang en --out data/dictionaries/en-curated.txt
```

**Expected**: each run prints entry counts per (tier, length) cell and exits 0. Validation rules V-D1…V-D6 ([data-model.md](data-model.md)) all pass: format, normalization, tier codes, definition present, no definition contains its word (whole-word, normalized), ≥50 entries per cell, every curated word present in the v1 acceptance list. Any violation exits non-zero and names the offending entries; inflected-form near-misses are printed as warnings.

## 2. Headless automated tests (constitution III/IV)

```bash
meson setup builddir   # or reuse the existing build dir
meson compile -C builddir
meson test -C builddir
```

**Expected**:

- New suites pass: `test_curated_dictionary` (v2 parsing, tier-filtered draw, definition lookup, malformed-line handling, unknown format version rejected), `test_difficulty` (enum ↔ GSettings string mapping, unknown string rejected).
- Amended suites pass: `test_settings` (difficulty default `medium`, round-trip, invalid value), round tests (target always matches language + length + tier, SC-004; deterministic `with_target` rejects a word outside the tier).
- New integration suite `test_difficulty_flow` passes: full rounds per difficulty with the real curated data; guesses validated against the v1 acceptance list (FR-008); settings lock mid-round; definition retrievable during the round (game-page display, FR-012) and exposed at round end on win/loss, with the abandon dialog exposing neither word nor definition.
- All pre-existing suites pass unchanged (regression).

Per constitution III, the new/amended tests are written and observed RED before implementation; record the RED output in the tasks' completion notes.

## 3. Manual IHM validation (REQUIRED while the automated-IHM exception is active)

Run the app (`meson compile -C builddir && ./builddir/src/oxymot` or the installed Flatpak/Snap) and execute:

1. **Difficulty selection (FR-001/002)**: on the starting page, select each of Easy / Medium / Hard, start a round each time. Expected: the selector reflects the persisted choice; rounds start normally.
2. **Default (spec assumption)**: with a fresh profile (no stored settings), the difficulty is Medium.
3. **Mid-round lock (FR-004)**: during a round, no settings control (including difficulty) is reachable; after the round ends, the starting page allows changing difficulty and the next round uses it.
4. **Tier semantics (FR-003, spot-check)**: Easy rounds produce common words, Hard rounds noticeably rarer/sustained words (cross-check a few targets against the curated file tiers).
5. **Definition during play (FR-012)**: start a round. Expected: the definition of the target word is displayed on the game page from the start of the round and remains visible until the round ends; it does not contain the target word.
6. **Definition on win (FR-012)**: win a round. Expected: the end-round dialog shows the target word and its definition in the active language.
7. **Definition on loss (FR-012)**: lose a round. Expected: the revealed target word is accompanied by its definition.
8. **Abandon (R-08)**: abandon a round. Expected: the end-round dialog shows neither the target word nor its definition.
9. **Guess acceptance (FR-008)**: submit a legitimate word that is NOT in the curated dictionary but IS in the v1 list. Expected: accepted (attempt consumed). Submit a non-word. Expected: rejected, no attempt consumed.
10. **Logging (FR-013)**: inspect structured logs after a round. Expected: `round_start` carries language, length, difficulty level only; no target word, definition, letters, or guesses anywhere.

Record each scenario as performed (date, build) or not performed — do not claim unexecuted validation.

## 4. Packaging regression

- Flatpak and Snap builds still bundle both v1 and v2 dictionary resources and the updated schema; the app starts and a round is playable in each package. (Only claim if actually executed.)
