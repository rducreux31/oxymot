# Maintainer scripts

Build-time tooling for Oxymot dictionaries. These are maintainer tools, not
player interfaces (constitution II). The application only reads the generated
files bundled in `data/dictionaries/`.

## expand-curated.py — curated dictionary expansion (feature 013)

Expands the curated dictionaries (`fr-curated.txt`, `en-curated.txt`) from
~120 to 600+ entries per language. Selects candidate words from the full
acceptance dictionaries (`fr.txt` / `en.txt`) by intersecting with
frequency-ranked lists, assigns difficulty tiers by frequency rank thirds,
samples per (tier, length) cell, fetches definitions from
Wiktionary/Wiktionnaire, and emits a raw TSV that `prepare-curated.py`
validates and writes.

### Procedure

```bash
# 1. Prepare frequency lists (one-time, maintainer)
#    French: scripts/frequency-lists/fr-lexique383.txt (Lexique383, CC BY-SA 4.0)
#    English: scripts/frequency-lists/en-frequency.txt (FrequencyWords, MIT)
#    Helper: scripts/prepare-frequency-lists.py --lang <fr|en>

# 2. Expand: select words + assign tiers + fetch definitions
scripts/expand-curated.py --lang fr \
    --acceptance data/dictionaries/fr.txt \
    --frequency scripts/frequency-lists/fr-lexique383.txt \
    --existing data/dictionaries/fr-curated.txt \
    --cell-target 50 \
    --out /tmp/fr-expanded.tsv

# 3. Validate + write (sole validator: V-D1..V-D6)
scripts/prepare-curated.py --lang fr \
    --input /tmp/fr-expanded.tsv \
    --out data/dictionaries/fr-curated.txt \
    --acceptance data/dictionaries/fr.txt --strict

# 4. Run the test suites:
python3 -m unittest discover -s scripts/tests -v
meson test -C build
```

### Options

- `--lang <fr|en>` : target language (required)
- `--acceptance <path>` : v1 full acceptance dictionary (required)
- `--frequency <path>` : frequency list `WORD<TAB>RANK` (required)
- `--existing <path>` : current curated v2 file for preservation (required)
- `--out <path>` : raw TSV output path (required)
- `--tier-overrides <path>` : optional `WORD<TAB>TIER` override file
- `--cache-dir <path>` : Wiktionary cache (default `scripts/.wiktionary-cache/`)
- `--offline` : cache only, no network
- `--refresh` : ignore cache, refetch everything
- `--cell-target <N>` : target entries per (tier, length) cell (default: 50)
- `--placeholder` : use tier-based placeholder definitions when fetch fails
  (useful for offline development)

### Word selection policy (research R-09)

- **Proper nouns**: excluded via normalization (pure A-Z, 7–10 letters) and
  frequency-list intersection. Residual proper nouns are excluded via the
  maintainer-reviewed frequency list preparation.
- **Abbreviations**: filtered out by the normalization rules (pure A-Z).
- **Offensive words**: excluded via the maintainer-reviewed exclusion list
  applied when preparing the frequency lists. The exclusion list is a committed
  maintainer input, not ad-hoc per-word editing (FR-009).

### Tier assignment

- Frequency rank thirds within the candidate pool: top third → E (Easy),
  middle third → M (Medium), bottom third → H (Hard).
- Existing curated entries keep their current tiers (FR-010).
- Maintainer overrides via `--tier-overrides` file (`WORD<TAB>TIER`).

See `specs/013-expand-curated-dictionaries/contracts/expand-script.md` for the
full CLI contract.

## enrich-definitions.py — definition enrichment (feature 009)

Fetches definitions from Wiktionary/Wiktionnaire (CC BY-SA 4.0) and emits a raw
TSV that `prepare-curated.py` validates and writes. French is the supported
language today; the script is language-parameterized (`--lang en` activates the
English Wiktionary patterns).

### Procedure (French)

```bash
# 1. Enrich: fetch wikitext (sequential, cached in scripts/.wiktionary-cache/)
#    and emit the raw TSV. Network needed only for cache misses.
scripts/enrich-definitions.py --lang fr \
    --input data/dictionaries/fr-curated.txt \
    --out /tmp/fr-enriched.tsv

# 2. Validate + write (sole validator: V-D1..V-D6, incl. the V-D4 rule that no
#    definition contains its target word).
scripts/prepare-curated.py --lang fr \
    --input /tmp/fr-enriched.tsv \
    --out data/dictionaries/fr-curated.txt \
    --acceptance data/dictionaries/fr.txt --strict

# 3. Update the attribution section in data/dictionaries/NOTICE.md
#    (retrieval date = the cache `fetched_at` date; CC BY-SA 4.0, share-alike).

# 3bis. Optional: maintainer definition overrides (project-owned fixes that
#       survive regeneration), then re-run steps 1-2 with --overrides:
scripts/enrich-definitions.py --lang fr \
    --input data/dictionaries/fr-curated.txt \
    --out /tmp/fr-enriched.tsv \
    --overrides scripts/definition-overrides-fr.tsv

# 4. Review the diff for definition quality, then run the test suites:
python3 -m unittest discover -s scripts/tests -v
meson test -C build
```

### Options

- `--offline` : cache only, no network. A cache miss keeps the current
  definition and is counted as `Fetch failed` in the report.
- `--refresh` : ignore the cache and refetch everything (mutually exclusive
  with `--offline`).
- `--cache-dir` : cache location (default `scripts/.wiktionary-cache/`,
  gitignored). Cache records store the raw wikitext + fetch date, so repeated
  runs with the same cache produce byte-identical output (rule E-05).
- `--overrides <file>` : maintainer override file (`WORD<TAB>definition`,
  `#` comments; see `scripts/definition-overrides-fr.tsv`). Overrides are
  project-owned definitions applied after sense selection — they win even over
  fetch failures — and must still satisfy the non-containment rules or they
  are rejected with a warning.

### Behavior notes

- WORD and TIER are never modified; only the definition column is enriched.
- Inflected forms (plurals, conjugations) whose entry is an inflection-of line
  inherit their lemma's definition (the non-containment filter still applies
  against the inflected word).
- A sense containing its target word is rejected — both as a whole word
  (V-D4) and as a substring of the normalized definition, mirroring the
  runtime integration test (FR-007: `!normalized_def.contains(target)`);
  e.g., "Fruit de l'abricotier." is rejected for ABRICOT. If no sense
  qualifies, the current definition is kept.
- Curated words are normalized (uppercase, accents stripped); when the exact
  page title is missing or has no French section, a search fallback tries the
  accented title (e.g., BEARNAISE -> béarnaise).
- Exit codes: 0 success (fallbacks may have occurred — read the report),
  1 usage/read/write error, 2 invalid input format. Output is written
  all-or-nothing (temp file + atomic rename).
- The stats report on stderr tracks the word-specific ratio (target ≥ 90%,
  SC-002).

See `specs/009-enrich-definitions/contracts/enrich-script.md` for the full
CLI contract and `specs/009-enrich-definitions/quickstart.md` for validation
scenarios.

## prepare-curated.py — curated dictionary validator/writer (feature 008)

Validates raw TSV input (format v2: `WORD<TAB>TIER<TAB>definition`) against
rules V-D1..V-D6 and writes `data/dictionaries/<lang>-curated.txt`.
Unchanged by feature 009; see `specs/008-difficulty-modes/` for details.

## prepare-dictionaries — v1 acceptance lists (feature 001)

Generates `fr.txt` / `en.txt` guess-acceptance lists. See
`data/dictionaries/NOTICE.md` for sources and licenses.
