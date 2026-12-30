# Research: Expand Curated Dictionaries (Both Languages)

Phase 0 output for feature 013. All unknowns from the Technical Context are resolved below.

## R-01: Word selection strategy

- **Decision**: Select words from the full acceptance dictionary (`fr.txt` / `en.txt`) by intersecting with a frequency-ranked list, then sampling to meet per-(tier, length) cell targets. The selection algorithm:
  1. Load the frequency list (word → rank, lower rank = more frequent).
  2. Filter the full dictionary to words present in the frequency list (guarantees real, attested words).
  3. Sort candidates by frequency rank (ascending = most frequent first).
  4. Assign tiers by frequency thirds within the candidate pool: top third → E, middle third → M, bottom third → H.
  5. For each (tier, length) cell, take the top-N most frequent words until the cell target is met (target: 50 per cell × 12 cells = 600 new entries per language).
  6. Always include the existing ~120 curated entries (FR-010), overriding their tier if the frequency-based assignment differs (existing entries keep their current tier unless a maintainer override says otherwise).
- **Rationale**: Frequency rank is the only objective, reproducible proxy for difficulty (feature 008 R-03). Intersecting with the frequency list filters out rare/obscure words that would make poor game targets. Per-cell sampling guarantees balanced coverage (FR-003, FR-004, SC-004). Preserving existing entries respects maintainer curation already done.
- **Alternatives considered**: (a) Random sampling from the full dictionary — rejected, no difficulty signal; (b) Hand-picking 600 words — rejected, does not scale, not reproducible (FR-009); (c) Using only word length as difficulty proxy — rejected, length alone is a poor difficulty signal (a 10-letter common word is easier than a 7-letter obscure one).

## R-02: Tier assignment at scale

- **Decision**: Extend the feature 008 R-03 approach (frequency thirds + maintainer overrides) to the expanded pool. The candidate pool is all words in the full dictionary that appear in the frequency list. Tiers are assigned by rank thirds within this pool. A maintainer override file (`scripts/tier-overrides-<lang>.tsv`, same pattern as `definition-overrides-fr.tsv`) maps individual words to a different tier. The existing ~120 curated entries retain their current tiers (they were already curated); new words get frequency-based tiers subject to overrides.
- **Rationale**: Frequency thirds is simple, objective, and reproducible. The override file handles edge cases (e.g., a frequent but formally rare word). Keeping existing tiers stable avoids surprising changes for words players may already know.
- **Alternatives considered**: (a) Absolute frequency thresholds (e.g., "rank < 5000 = Easy") — rejected, thresholds vary wildly between languages and corpus sizes; (b) CEFR-level lists — rejected, aligned with learner levels rather than native-speaker frequency; (c) Machine-learning difficulty prediction — rejected, over-engineering (constitution VII).

## R-03: English frequency list source and license

- **Decision**: Use the **Wiktionary frequency lists** derived from the **OpenSubtitles corpus** (available at `https://github.com/hermitdave/FrequencyWords` — `en_50k.txt` or similar). License: the frequency data is derived from OpenSubtitles (CC BY-SA 4.0 for the corpus; the frequency list itself is released under MIT by the repository author). Attribution recorded in NOTICE.md. For French, use **Lexique383** (http://www.lexique.org, CC BY-SA 4.0) as already decided in feature 008 R-03.
- **Rationale**: OpenSubtitles frequency lists are widely used, well-maintained, cover both languages with the same methodology, and have clear licensing. Lexique383 is the established French choice from feature 008. Using parallel sources for both languages keeps the methodology consistent.
- **Alternatives considered**: (a) Google N-grams — rejected, license restrictions on redistribution; (b) wordfreq Python package — rejected, adds a dependency for a maintainer tool; (c) COCA/COCA-style corpora — rejected, license cost; (d) Different sources per language — rejected, inconsistent methodology.

## R-04: English definition sourcing

- **Decision**: Use Wiktionary (`en.wiktionary.org`) via the existing `scripts/enrich-definitions.py` extraction pipeline (feature 009). The script already supports `--lang en` (confirmed: domain `en.wiktionary.org`, section regex `^english$`). The new `expand-curated.py` imports the extraction/cleaning/filter functions from `enrich-definitions.py` rather than duplicating them. Definitions are fetched for all new words; existing words keep their current definitions (already enriched for FR via feature 009; EN existing words have placeholder definitions that will be enriched in the same pass).
- **Rationale**: Reuses the tested, fixture-covered extraction pipeline. Wiktionary is CC BY-SA 4.0 with established attribution workflow (feature 009 R-02). No new parsing code needed.
- **Alternatives considered**: (a) Write project-original definitions for 480 new EN words — rejected, not credible at scale; (b) Use a different dictionary API — rejected, licensing and coverage unclear; (c) Ship without definitions for new words — rejected, violates FR-005 and SC-003.

## R-05: Pipeline shape

- **Decision**: New script `scripts/expand-curated.py` with three responsibilities:
  1. **Select**: word selection + tier assignment (R-01, R-02) — pure computation, no network.
  2. **Define**: fetch definitions from Wiktionary/Wiktionnaire by importing and calling functions from `enrich-definitions.py` (R-04) — network + cache.
  3. **Emit**: write raw TSV (WORD<TAB>TIER<TAB>definition) + stats report.
  
  The existing, unchanged `scripts/prepare-curated.py` remains the sole validator (V-D1..V-D6) and writer. The script supports `--offline` (cache only) and `--refresh` modes, same as `enrich-definitions.py`.
- **Rationale**: Single responsibility per script; the non-containment guarantee stays enforced by the already-tested validator; the extraction pipeline is imported rather than duplicated (constitution VII); the select step is independently testable without network.
- **Alternatives considered**: (a) Extending `enrich-definitions.py` with selection logic — rejected, mixes concerns (enrichment vs. expansion are different operations); (b) Merging into `prepare-curated.py` — rejected, mixes network fetching with validation; (c) Writing the curated file directly — rejected, bypasses V-D1..V-D6 validation.

## R-06: Coverage floor V-D5 compatibility

- **Decision**: The existing V-D5 coverage floor is ≥10 entries per (language, tier, length) cell (24 cells across both languages, ≥240 total). The expansion script targets **50 per cell** (12 cells per language × 50 = 600 new entries per language, plus the ~120 preserved existing entries), giving a 5× margin above the V-D5 floor. If frequency data is insufficient to fill a cell to 50, the script fills to the maximum available and reports a warning; `prepare-curated.py --strict` will catch any cell below 10.
- **Rationale**: 50/cell × 4 lengths = 200 new entries per tier, plus ~40 preserved existing entries per tier (≈240/tier), satisfying FR-003 (≥150/tier) and FR-001/FR-002 (≥600 per language). An earlier draft of this decision targeted 25/cell, which capped tier totals at ~140 and could not satisfy FR-003; corrected to 50/cell (spec analysis finding C1).
- **Alternatives considered**: (a) Lowering the V-D5 floor — rejected, the floor exists to guarantee playability; (b) Targeting exactly 600 — rejected, rounding and availability vary; target 50/cell with flex.

## R-07: Version bump

- **Decision**: 1.7.0 → **1.8.0** (MINOR).
- **Rationale**: Player-visible content feature (5× more target words) with no breaking change and no API removal; constitution VI requires MAJOR only for breaking changes. Dictionary format v2 is unchanged.

## R-08: Frequency list storage

- **Decision**: Frequency list files are stored in `scripts/frequency-lists/` and **committed to git** (not gitignored). Rationale: the files are small (~50K words, ~500KB each), committing them makes regeneration fully reproducible from a clean checkout without network access (FR-007, SC-006), and the licenses (CC BY-SA 4.0 for Lexique383, MIT for the OpenSubtitles-derived list) permit redistribution with attribution in NOTICE.md.
- **Rationale**: Reproducibility is a hard requirement (FR-007). Downloading frequency lists at regeneration time would make the pipeline network-dependent and non-reproducible if sources change. The files are small enough that committing them is reasonable.
- **Alternatives considered**: (a) Gitignore and download on demand — rejected, breaks reproducibility; (b) Embed frequency data in the script — rejected, mixing data with code, harder to update.

## R-09: Proper nouns, abbreviations, and offensive words

- **Decision**: Proper nouns, abbreviations, and offensive words are excluded from candidate selection (spec.md Edge Cases). Abbreviations and most proper nouns are filtered out by the normalization rules (pure A-Z, 7–10 letters) and the frequency-list intersection; residual proper nouns and offensive words are excluded via a maintainer-reviewed exclusion list applied when preparing the frequency lists (tasks T004/T005). The policy is documented in `scripts/README.md` and `quickstart.md` (task T038).
- **Rationale**: Keeps the game family-friendly and the word pool unambiguous, while remaining reproducible — the exclusion list is a committed maintainer input, not ad-hoc per-word editing (FR-009).
- **Alternatives considered**: (a) Including everything from the full dictionary — rejected, proper nouns and offensive words make poor game targets; (b) Automated profanity detection — rejected, over-engineering for a maintainer tool (constitution VII).

## Open items

None. All Technical Context unknowns are resolved.
