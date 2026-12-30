# Implementation Plan: Enriched Dictionary Definitions

**Branch**: `009-enrich-definitions` | **Date**: 2026-12-30 | **Spec**: [spec.md](spec.md)

**Scope revision (2026-12-30, user decision)**: first increment is **French-only**
(Wiktionnaire → `fr-curated.txt`); English is deferred. The script is built
language-parameterized (endpoint + section patterns) so the English phase is a later,
cheap increment. Tracked under goal `goal-112bd9cac8bb2ad3` (500k token budget).

## Summary

Replace the placeholder definitions in the curated dictionaries (`fr-curated.txt`, `en-curated.txt`, format v2) with real definitions sourced from Wiktionary (English) and Wiktionnaire (French), fetched at dictionary-generation time by a new maintainer script and bundled with the application for fully offline play. Every definition is validated by the existing non-containment rule (V-D4: no whole-word token of the normalized definition equals the target word); words with no qualifying sense keep their current definition as fallback. Technically: a new stdlib-only Python maintainer script `scripts/enrich-definitions.py` reads the existing curated v2 file, preserves WORD and TIER, fetches wikitext via the MediaWiki Action API (sequential requests, descriptive User-Agent, local cache for reproducibility), extracts and cleans candidate senses, applies the non-containment filter, and emits a raw TSV that the existing, unchanged `scripts/prepare-curated.py` validates and writes. No Vala/runtime code changes: definitions are already displayed during rounds and at round end (feature 008, R-08). Attribution (CC BY-SA 4.0, retrieval date) is added to `data/dictionaries/NOTICE.md`. Version bump 1.4.0 → 1.5.0 (MINOR, additive data + maintainer tooling).

## Technical Context

**Language/Version**: Python 3 (stdlib only) for the new maintainer enrichment script, alongside the existing `scripts/prepare-curated.py` pattern; no Vala changes
**Primary Dependencies**: MediaWiki Action API (`action=parse&prop=wikitext`) over HTTPS via Python stdlib (`urllib`); no new runtime dependency, no third-party Python packages
**Storage**: Bundled GResource data files (`data/dictionaries/*-curated.txt`, format v2 unchanged); maintainer-local fetch cache `scripts/.wiktionary-cache/` (gitignored); no new persisted runtime state
**Testing**: Python `unittest` suites for the extraction/cleaning/filter logic (RED first, fixture-based, no network); end-to-end pipeline test using cached fixtures; existing Vala test suites run as regression (unchanged runtime); no automated IHM tests under the temporary constitution exception — manual IHM validation documented in quickstart.md
**Target Platform**: GNOME desktop (runtime unchanged); maintainer script runs on the developer machine (Linux, Python 3)
**Project Type**: Desktop application; this feature is build-time data tooling + bundled data only
**Performance Goals**: Negligible — one-time maintainer run over ~250 curated entries (2 languages); sequential API requests at well under the ~200 req/min unauthenticated limit
**Constraints**: No CLI target or player-facing interface (script is a maintainer build-time tool, same status as `prepare-curated.py`); definitions must never contain the target word (V-D4, enforced by the existing validator); offline play guaranteed (definitions bundled, no runtime lookup); CC BY-SA 4.0 attribution and share-alike recorded in NOTICE.md; network failure during enrichment leaves existing dictionary files untouched; game runtime and logs unchanged
**Scale/Scope**: 1 new maintainer script (~400 lines + tests), 2 regenerated data files (~125 entries each), 1 amended NOTICE.md, 1 new gitignore entry, 0 Vala source changes, version bump to 1.5.0

## Constitution Check

*GATE: Must pass before Phase 0 research and again after Phase 1 design.*

- **I. Library-First — PASS**: no game-rule or library change; the enrichment pipeline is maintainer tooling around the existing `liboxymot-dict` data format, which is untouched. Definition lookup remains public API of `liboxymot-dict`.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface; `enrich-definitions.py` is a maintainer build-time tool, not a player interface (same status as the existing `scripts/prepare-dictionaries` and `scripts/prepare-curated.py`).
- **III. Test-First for Game Logic — PASS (planned)**: no game logic is modified. New Python unit tests for sense extraction, cleaning, and filtering are written first, user-approved, and observed RED before implementation. Automated IHM tests remain deferred by the 2026-12-29 user-approved exception; manual IHM validation is documented in quickstart.md.
- **IV. Integration Testing — PASS (planned)**: an end-to-end pipeline test (fixture wikitext → enriched TSV → `prepare-curated.py` validation) covers the script contract; all existing Vala unit/integration suites run as regression to prove the runtime is unaffected.
- **V. Observability — PASS**: no new logging and no log content changes; the definition non-containment guarantee continues to be enforced at data-validation time (V-D4) by the existing validator, so player-display rules are unchanged.
- **VI. Versioning — PASS**: dictionary format v2 is unchanged (no breaking change); enriched data files are additive content; application version 1.4.0 → 1.5.0 (MINOR — player-visible content feature, no API removal).
- **VII. Simplicity — PASS**: one new stdlib-only maintainer script that reuses the existing validator instead of duplicating it; no new library, build target, runtime dependency, or UI element. The alternative (runtime lookup or a parsing dependency) was rejected — see research R-05/R-07.

## Project Structure

### Documentation (this feature)

```text
specs/009-enrich-definitions/
├── spec.md
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   ├── enrich-script.md      # CLI contract of scripts/enrich-definitions.py
│   ├── dictionary-format.md  # v2 format unchanged; definition column semantics
│   └── attribution.md        # NOTICE.md CC BY-SA 4.0 attribution requirements
└── tasks.md                   # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
data/dictionaries/
├── fr-curated.txt         # REGENERATED: definitions enriched from Wiktionnaire
├── en-curated.txt         # REGENERATED: definitions enriched from Wiktionary
└── NOTICE.md              # + Wiktionary/Wiktionnaire attribution (CC BY-SA 4.0,
                           #   retrieval date, share-alike note for derived files)

scripts/
├── enrich-definitions.py  # NEW: fetch + extract + filter + emit raw TSV (stdlib only)
├── prepare-curated.py     # UNCHANGED: sole validator/writer (V-D1..V-D6)
├── .wiktionary-cache/     # NEW gitignored maintainer-local fetch cache
└── tests/
    ├── test_enrich_extract.py   # NEW (RED first): wikitext subset extraction/cleaning
    ├── test_enrich_filter.py    # NEW (RED first): non-containment + fallback logic
    └── fixtures/                # NEW: sample wikitext pages (fr/en, lemma/inflected)

.gitignore                # + scripts/.wiktionary-cache/
meson.build               # version 1.4.0 -> 1.5.0
```

**Structure Decision**: existing layout is reused; the feature adds exactly one maintainer script plus its tests and fixtures, regenerates two data files, and amends NOTICE.md, .gitignore, and the version string. No Vala source, UI, settings, or build-target changes.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: MediaWiki Action API (`action=parse&prop=wikitext`) with sequential requests, descriptive User-Agent, and `Retry-After` handling (R-01); CC BY-SA 4.0 license confirmed with attribution + retrieval date in NOTICE.md (R-02); documented wikitext subset extraction — language section, POS sections, `#` sense lines, template/link/markup cleaning (R-03); inflected forms resolved via lemma fetch when the entry is an inflection-of redirect (R-04); gitignored local wikitext cache with `--offline` mode for reproducible regeneration and untouched files on failure (R-05); two-step pipeline — `enrich-definitions.py` emits raw TSV, existing `prepare-curated.py` remains sole validator/writer (R-06); stdlib-only parsing, no mwparserfromhell dependency (R-07); MINOR bump to 1.5.0 (R-08). No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/enrich-script.md](contracts/enrich-script.md), [contracts/dictionary-format.md](contracts/dictionary-format.md), [contracts/attribution.md](contracts/attribution.md), and [quickstart.md](quickstart.md).

### Pipeline overview

```text
Existing curated v2 file (WORD, TIER, current definition)
  -> enrich-definitions.py --lang <fr|en>
       for each word (sequential, cached):
         fetch wikitext (Action API) or read cache
         extract candidate senses (language section -> POS sections -> # lines)
         clean wikitext subset (templates, links, markup)
         if entry is an inflection-of form: also fetch lemma, use its senses
         keep first sense whose normalized tokens do not contain the word (V-D4 rule)
         else: keep current definition (fallback, FR-004)
       emit raw TSV (WORD<TAB>TIER<TAB>definition) + stats report
  -> prepare-curated.py (unchanged) validates V-D1..V-D6 and writes the curated file
  -> atomically replaces data/dictionaries/<lang>-curated.txt only on success
```

### Post-design Constitution re-check

All gates still PASS: the design adds no runtime code, no player interface, no log content, and no format change; the only new tests are maintainer-script unit tests (written RED first) plus a fixture-based pipeline test; simplicity is preserved by reusing the existing validator and stdlib-only parsing.
