# Maintainer scripts

Build-time tooling for Oxymot dictionaries. These are maintainer tools, not
player interfaces (constitution II). The application only reads the generated
files bundled in `data/dictionaries/`.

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
