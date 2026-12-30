# Research: Difficulty Modes & Curated Dictionary

**Date**: 2026-12-30
**Feature**: `008-difficulty-modes`
**Spec**: [spec.md](spec.md)

## R-01: Curated dictionary file format (version 2)

- **Decision**: New versioned format, header line `# oxymot-dictionary-format: 2`, one entry per line as `WORD<TAB>TIER<TAB>definition`. Tier codes: `E` (Easy), `M` (Medium), `H` (Hard). Lines starting with `#` are comments. Entries sorted by word in byte order. Files: `data/dictionaries/fr-curated.txt`, `data/dictionaries/en-curated.txt`, bundled via GResource as `/org/oxymot/dictionaries/<lang>-curated.txt`.
- **Rationale**: Tab is the only separator that cannot appear inside a normalized word (A–Z only) and is vanishingly rare in definitions; unlike `|` or `;` it needs no escaping. The versioned header follows the existing v1 convention (constitution VI) and lets the loader reject unknown versions explicitly. Keeping the definition in its original script (accents, punctuation) preserves display quality — only the *word* is normalized, mirroring how player input is normalized at runtime.
- **Alternatives considered**: JSON Lines (verbose, harder to diff/review by hand); one file per tier (proliferates files, duplicates words across tiers); reusing v1 format with side-car definition files (two files to keep in sync, no atomic validation).

## R-02: "Definition must not contain the word" — exact rule

- **Decision**: After normalizing the definition (NFD, strip combining marks, uppercase — the same `normalize()` as `src/dict/normalize.vala`), tokenize on non-A–Z characters; the entry is rejected if any token equals the defined word. Comparison is whole-word, case- and accent-insensitive.
- **Rationale**: FR-007 requires case/accent-insensitive non-containment. Whole-word token matching satisfies this without the false positives of substring matching (e.g. a substring rule would reject a definition of `AMOUR` containing "amoureux", or `ETRE` inside another word). Inflected forms (plurals, conjugations) are not caught automatically — accepted as a maintainer-review responsibility, documented in the preparation script output as warnings.
- **Alternatives considered**: Raw substring match (too strict, false positives); stemmer-based matching (heavy dependency, over-engineering for a curation-time check).

## R-03: Frequency sources and tier assignment

- **Decision**: Tier assignment happens at preparation time from frequency-ranked word lists, with a maintainer override file per language. French: Lexique383 (http://www.lexique.org, CC BY-SA 4.0) — book + film-subtitle frequencies. English: an open frequency-ranked list (e.g. Wiktionary frequency lists / wordfreq-derived, license recorded in NOTICE.md). Default thresholds: top-ranked third of the curated candidate pool → Easy, middle third → Medium, remainder → Hard; the override file maps individual words to a different tier (used to promote sustained/rare words into Hard and to fix misclassifications). Thresholds and overrides are maintainer inputs, not runtime logic.
- **Rationale**: The spec fixes tiers by frequency ("most common / less frequent / sustained, rare"); frequency rank is the only objective, testable proxy, and "soutenu" (formal register) correlates with low frequency in general corpora. Runtime only reads the assigned tier (spec assumption), keeping the app simple (constitution VII).
- **Alternatives considered**: Runtime frequency lookup (rejected — spec assumption, adds dependency); hand-assigning every tier (does not scale to ≥1200 entries, SC-003); CEFR-level word lists (aligned with learner levels rather than the requested frequency semantics).

## R-04: Definition sources and licensing

- **Decision**: Bootstrap definitions from Wiktionary (French and English editions), then maintainer review. Wiktionary content is CC BY-SA 4.0: attribution ("Based on Wiktionary content as of <date>, CC BY-SA 4.0") and the license text ship in `data/dictionaries/NOTICE.md`, and the share-alike obligation is recorded there for the derived curated files. Long-term goal: replace with project-owned definitions.
- **Rationale**: Writing ≥1200 quality definitions by hand before any release is not credible; Wiktionary provides licensed, multilingual definitions with the attribution workflow already established by the project (existing NOTICE.md for the v1 lists). CC BY-SA attribution in an offline app is satisfied via the credits/license file.
- **Alternatives considered**: Dicollecte (French; word forms, not definitions); commercial dictionary APIs (license cost, runtime dependency); machine-generated definitions (quality risk for a vocabulary-teaching feature).

## R-05: Guess acceptance lists (FR-008, user-confirmed)

- **Decision**: The existing v1 files (`fr.txt`, `en.txt`, ~200k words each) are retained and loaded by the existing `Dictionary` class, but their role is narrowed to guess acceptance only. Target words come exclusively from the new curated v2 files. Both are bundled and loaded at startup. The French v1 file is regenerated from the MPL 2.0 Dicollecte mirror (R-12) — same role, clean license.
- **Rationale**: User-confirmed option A in spec FR-008. Reuses existing files, loader, and tests with zero data regeneration; preserves the exact current guess-rejection behavior.
- **Alternatives considered**: No dictionary check on guesses (rejected by user); curated-only validation (rejected by user — would reject most legitimate words).

## R-06: Settings storage for difficulty

- **Decision**: New GSettings key `difficulty`, type `s`, choices `"easy"`/`"medium"`/`"hard"`, default `"medium"`, in the existing `org.oxymot` schema. Read/write via `Oxymot.Core.Settings` like `language` and `word-length`. Mid-round lock enforced structurally by the UI (no settings controls during a round), same pattern as `language`.
- **Rationale**: Matches the existing settings contract and test patterns (`test_settings`, `test_settings_lock`); default Medium implements the spec assumption and keeps behavior stable for existing users.
- **Alternatives considered**: Enum int key (GSettings choices on strings are self-documenting in dconf-editor); per-round only, non-persisted (rejected — players expect their choice to persist like language).

## R-07: Round and dictionary API changes

- **Decision**: `DifficultyLevel` enum (`EASY/MEDIUM/HARD`) in `src/dict/difficulty.vala` with GSettings string mapping. New `CuratedDictionary` class in `liboxymot-dict` (format v2 loader; `pick_target(length, tier)`, `definition_of(word)`, per-(length,tier) lists reusing the v1 `words_by_length` pattern). `Round` constructor gains a `difficulty` parameter and draws the target from the curated dictionary; `Round.with_target` (deterministic test constructor) additionally validates that the target belongs to the curated entries for (language, length, difficulty). Guess membership still checks the v1 acceptance `Dictionary`.
- **Rationale**: Keeps game rules in GTK-free libraries (constitution I); the deterministic constructor validating tier membership keeps integration tests honest (SC-004) instead of bypassing the tier rule.
- **Alternatives considered**: Passing difficulty only to the UI and filtering there (rejected — game rule must live in core); merging curated + acceptance into one loader (rejected — different formats, different roles, simpler to keep separate classes).

## R-08: Definition display timing

- **Decision** (revised 2026-12-30, user-confirmed): the definition of the target word is displayed on the game page throughout the round, from round start to round end — it is the clue from which the player deduces the word. `EndRoundDialog` additionally shows the definition together with the target word on WIN and LOSS. On ABANDONED, the end dialog shows neither word nor definition (extends the existing rule that the target stays hidden on abandon; the definition was already visible during play).
- **Rationale**: User-confirmed gameplay change — the player must find the word corresponding to its definition, so the definition is visible during play. This makes FR-007 (definition must not contain the word) gameplay-critical rather than mere curation hygiene. Abandon deliberately never reveals the target in the end dialog (existing FR-011 of spec 001).
- **Alternatives considered**: Definition on demand during play (rejected — user wants it permanently visible); definition only at round end (superseded by the user-confirmed change); definition only on loss (rejected — spec says win or loss).

## R-09: Logging

- **Decision**: `log_round_start` gains a `difficulty` field (level name only); `log_dictionary_loaded` reports acceptance-word and curated-entry counts separately. No new log events carry word or definition content.
- **Rationale**: Difficulty level, language, and word length are already logged and are not secret; constitution V and FR-013 prohibit target word, definition, letters, positions, and guesses.
- **Alternatives considered**: No logging change (rejected — observability of the new setting aids support); logging definitions (prohibited).

## R-10: Version bump

- **Decision**: 1.3.0 → 1.4.0 (MINOR).
- **Rationale**: Additive settings key with a behavior-preserving default, new data format version shipped alongside v1 (nothing removed), new UI controls. Target-word provenance changes (curated instead of the full list), which is a visible behavior change but not a breaking one: no API, format, or save-data removal. MAJOR is not warranted; the change is not merely a patch because players see new behavior.
- **Alternatives considered**: MAJOR (overkill — nothing breaks); BUILD/patch (understates a player-visible feature).

## R-11: Corpus size and curation workload

- **Decision**: SC-003 (≥50 words per language × tier × length) implies ≥1200 curated entries minimum (2 languages × 3 tiers × 4 lengths × 50). The preparation script validates this floor and fails loudly below it. Bootstrapping pipeline: frequency list → candidate words (7–10 letters, in the v1 acceptance list) → tier by rank → definitions from Wiktionary → validation (R-02 rule) → maintainer review of warnings (inflections, odd definitions) → commit.
- **Rationale**: Makes the curation effort explicit and mechanically checked rather than aspirational; the pipeline reuses the existing `scripts/prepare-dictionaries` normalization code.
- **Alternatives considered**: Lower floor per cell (rejected — SC-003 is a spec success criterion); runtime fallback when a tier/length cell is empty (rejected — spec edge case: prevented at preparation time, not handled at runtime).

## R-12: French acceptance list source — replace the GPL-3.0 deviation (user-confirmed 2026-12-30)

- **Decision**: Regenerate `data/dictionaries/fr.txt` from the **Dicollecte « Classique » v7.7 dictionary as mirrored in `LibreOffice/dictionaries`** (`fr_FR/dictionaries/fr.dic` + `fr.aff`, <https://github.com/LibreOffice/dictionaries>), licensed **MPL 2.0** (stated in `fr_FR/dictionaries/README_dict_fr.txt`). The LouanBen/wordle-fr source (GPL-3.0) is dropped. **Expansion method (executed 2026-12-30)**: the dictionary uses `FLAG long` (two-character flags), which the classic `unmunch` tool does NOT support (verified: garbage output). Forms were generated as a superset (PFX/SFX rules applied without conditions, derivation depth ≤ 3, continuation flags propagated) and then filtered through the reference Hunspell 1.7.2 engine (`hunspell -G` batch mode), keeping only engine-accepted forms. Result: 2 850 218 accepted forms → 200 456 normalized words of 7–10 letters (vs 202 807 previously; ~178k shared, differences traced to roots absent from Classique 7.7). Nine test words that left the dictionary were replaced with engine-verified equivalents preserving each test's green-position semantics (ABACOST→ABATTIS/ABATTIT, ABACOSTS→ABATTOIR, BEDEASTE→BENEVOLE, BELARUSSE→BELASSIEZ, BELARUSSES→BELFORTAIN, BABOLAT→BABELAT, BABALLE→BABELLE, BABICHE→BABIOLE); full suite 16/16 green.
- **Rationale**: This is exactly what the format v1 contract already specified (Dicollecte, MPL 2.0) — the GPL-3.0 list was only a development fallback flagged in NOTICE.md. MPL 2.0 is file-level weak copyleft, bundle-compatible with Flatpak/Snap provided attribution and the license text ship in NOTICE.md (already the project pattern). Drop-in: same pipeline, same normalization, no code change; only the fetch/expand step and NOTICE.md change. CC BY-SA alternatives (Lexique383, verbarium/french-dictionary) were evaluated and rejected by the user — share-alike obligations on data files are heavier than MPL 2.0.
- **Alternatives considered**: Lexique383/400 (CC BY-SA 4.0 — rejected by user); verbarium/french-dictionary (CC BY-SA 4.0 — rejected by user); keeping the GPL-3.0 list (rejected — blocks public release); Grammalecte directly (GPLv3 code, no better); fetching from dicollecte.org (domain lapsed).

## Open items

None. No NEEDS CLARIFICATION remains in the spec or technical context.
