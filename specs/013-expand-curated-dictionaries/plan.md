# Implementation Plan: Expand Curated Dictionaries (Both Languages)

**Branch**: `013-expand-curated-dictionaries` | **Date**: 2026-12-30 | **Spec**: [spec.md](spec.md)

## Summary

Expand the curated dictionaries (`fr-curated.txt`, `en-curated.txt`, format v2) from ~120 entries per language to 600+ entries per language (5× increase), drawn from the full acceptance dictionaries (`fr.txt` ~200K words, `en.txt` ~214K words). A new maintainer script `scripts/expand-curated.py` selects candidate words from the full dictionaries, assigns difficulty tiers using frequency-ranked lists (Lexique383 for French, an open frequency list for English — both already researched in feature 008 R-03), fetches definitions from Wiktionnaire/Wiktionary (reusing the extraction pipeline from `scripts/enrich-definitions.py`, feature 009), and emits a raw TSV that the existing, unchanged `scripts/prepare-curated.py` validates (V-D1..V-D6) and writes. No Vala/runtime code changes: target selection already draws from the curated dictionary (feature 008, R-07). Version bump 1.7.0 → 1.8.0 (MINOR, additive data + maintainer tooling).

## Technical Context

**Language/Version**: Python 3 (stdlib only) for the new maintainer script, alongside existing `scripts/enrich-definitions.py` and `scripts/prepare-curated.py`; no Vala changes
**Primary Dependencies**: MediaWiki Action API (`action=parse&prop=wikitext`) via Python stdlib (`urllib`) — same pattern as feature 009; frequency-ranked word lists (Lexique383 for FR, open list for EN) as maintainer inputs; no new runtime dependency
**Storage**: Bundled GResource data files (`data/dictionaries/*-curated.txt`, format v2 unchanged); maintainer-local fetch cache `scripts/.wiktionary-cache/` (gitignored, shared with feature 009); frequency list files as maintainer inputs, committed to git (research R-08); no new persisted runtime state
**Testing**: Python `unittest` suites for word selection and tier assignment logic (RED first, fixture-based, no network); end-to-end pipeline test using cached fixtures; existing Vala test suites run as regression (unchanged runtime); automated GUI tests (tests/gui/) run as regression — no IHM changes expected
**Target Platform**: GNOME desktop (runtime unchanged); maintainer script runs on the developer machine (Linux, Python 3)
**Project Type**: Desktop application; this feature is build-time data tooling + bundled data only
**Performance Goals**: Negligible — one-time maintainer run over ~1200 curated entries (2 languages × 600); sequential API requests at well under the ~200 req/min unauthenticated limit
**Constraints**: No CLI target or player-facing interface (script is a maintainer build-time tool, same status as `prepare-curated.py` and `enrich-definitions.py`); definitions must never contain the target word (V-D4, enforced by the existing validator); offline play guaranteed (definitions bundled, no runtime lookup); CC BY-SA 4.0 attribution and share-alike recorded in NOTICE.md; network failure during enrichment leaves existing dictionary files untouched; game runtime and logs unchanged; coverage floor V-D5 (≥10 per cell) must still pass with the expanded set
**Scale/Scope**: 1 new maintainer script (~300 lines + tests), 2 regenerated data files (~600 entries each), 1 amended NOTICE.md, 0 Vala source changes, version bump to 1.8.0

## Constitution Check

*GATE: Must pass before Phase 0 research and again after Phase 1 design.*

- **I. Library-First — PASS**: no game-rule or library change; the expansion pipeline is maintainer tooling around the existing `liboxymot-dict` data format, which is untouched. Target selection remains public API of `liboxymot-dict`.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface; `expand-curated.py` is a maintainer build-time tool, not a player interface (same status as the existing `scripts/prepare-dictionaries`, `scripts/prepare-curated.py`, and `scripts/enrich-definitions.py`).
- **III. Test-First for Game Logic — PASS (planned)**: no game logic is modified. New Python unit tests for word selection and tier assignment are written first, user-approved, and observed RED before implementation. No IHM changes; existing automated GUI tests run as regression.
- **IV. Integration Testing — PASS (planned)**: an end-to-end pipeline test (fixture word list + cached wikitext → expanded TSV → `prepare-curated.py` validation) covers the script contract; all existing Vala unit/integration/GUI suites run as regression to prove the runtime is unaffected.
- **V. Observability — PASS**: no new logging and no log content changes; the definition non-containment guarantee continues to be enforced at data-validation time (V-D4) by the existing validator, so player-display rules are unchanged.
- **VI. Versioning — PASS**: dictionary format v2 is unchanged (no breaking change); expanded data files are additive content; application version 1.7.0 → 1.8.0 (MINOR — player-visible content feature, no API removal).
- **VII. Simplicity — PASS**: one new stdlib-only maintainer script that reuses the existing validator and the existing Wiktionary extraction pipeline instead of duplicating them; no new library, build target, runtime dependency, or UI element.

## Project Structure

### Documentation (this feature)

```text
specs/013-expand-curated-dictionaries/
├── spec.md
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   ├── expand-script.md       # CLI contract of scripts/expand-curated.py
│   ├── dictionary-format.md   # v2 format unchanged; reference
│   └── frequency-lists.md     # frequency list sources, licenses, formats
└── tasks.md                   # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
data/dictionaries/
├── fr-curated.txt         # REGENERATED: expanded from ~120 to 600+ entries
├── en-curated.txt         # REGENERATED: expanded from ~120 to 600+ entries
└── NOTICE.md              # + updated attribution (frequency list sources, retrieval dates)

scripts/
├── expand-curated.py      # NEW: select words + assign tiers + fetch definitions + emit raw TSV
├── enrich-definitions.py  # REUSED: extraction/cleaning/filter functions imported
├── prepare-curated.py     # UNCHANGED: sole validator/writer (V-D1..V-D6)
├── .wiktionary-cache/     # EXISTING gitignored cache (shared with feature 009)
├── frequency-lists/       # NEW: maintainer frequency list inputs (see contracts/frequency-lists.md)
│   ├── fr-lexique383.txt  # Lexique383 frequency ranks (CC BY-SA 4.0)
│   └── en-frequency.txt   # Open English frequency list (license per research R-02)
└── tests/
    ├── test_expand_select.py    # NEW (RED first): word selection + tier assignment logic
    ├── test_expand_pipeline.py  # NEW (RED first): end-to-end with fixtures
    └── fixtures/                # NEW: sample word lists, frequency data, wikitext

meson.build               # version 1.7.0 -> 1.8.0
```

**Structure Decision**: existing layout is reused; the feature adds exactly one maintainer script plus its tests and fixtures, regenerates two data files, and amends NOTICE.md and the version string. No Vala source, UI, settings, or build-target changes.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: word selection strategy — frequency-ranked sampling with length/tier balancing (R-01); tier assignment — frequency thirds with maintainer overrides, extending feature 008 R-03 to scale (R-02); English frequency list source and license (R-03); English definition sourcing — Wiktionary via existing `enrich-definitions.py` pipeline (R-04); pipeline shape — new `expand-curated.py` imports extraction functions from `enrich-definitions.py`, emits raw TSV for unchanged `prepare-curated.py` (R-05); coverage floor V-D5 compatibility with 600 entries (R-06); MINOR bump to 1.8.0 (R-07). No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/expand-script.md](contracts/expand-script.md), [contracts/dictionary-format.md](contracts/dictionary-format.md), [contracts/frequency-lists.md](contracts/frequency-lists.md), and [quickstart.md](quickstart.md).

### Pipeline overview

```text
Full acceptance dictionary (fr.txt / en.txt, ~200K words)
  -> expand-curated.py --lang <fr|en>
       1. Load frequency list (Lexique383 for FR, open list for EN)
       2. Filter full dictionary to words present in frequency list
       3. Rank by frequency; assign tiers by thirds (E=top, M=middle, H=bottom)
       4. Apply maintainer tier overrides (existing pattern from feature 008)
       5. Select top N per (tier, length) cell to meet coverage targets
       6. Preserve existing ~120 curated entries (FR-010)
       7. For each selected word: fetch definition from Wiktionary/Wiktionnaire
          (reusing enrich-definitions.py extraction pipeline + cache)
       8. Emit raw TSV (WORD<TAB>TIER<TAB>definition) + stats report
  -> prepare-curated.py (unchanged) validates V-D1..V-D6 and writes the curated file
  -> atomically replaces data/dictionaries/<lang>-curated.txt only on success
```

### Post-design Constitution re-check

All gates still PASS: the design adds no runtime code, no player interface, no log content, and no format change; the only new tests are maintainer-script unit tests (written RED first) plus a fixture-based pipeline test; simplicity is preserved by reusing the existing validator and the existing Wiktionary extraction pipeline.
