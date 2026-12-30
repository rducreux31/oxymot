# Quickstart: Validating Enriched Dictionary Definitions

Runnable validation scenarios for feature 009. Prerequisites: Python 3 on the
maintainer machine; the project builds as usual with Meson.

## 1. Unit tests (RED first, then GREEN)

```bash
python3 -m unittest discover -s scripts/tests -v
```

Expected: extraction/cleaning tests (`test_enrich_extract.py`) and
filter/fallback tests (`test_enrich_filter.py`) pass against the fixture wikitext
pages in `scripts/tests/fixtures/` (fr/en, lemma and inflected-form pages,
senses containing the target word, empty-after-cleaning senses). No network is
used by these tests.

## 2. End-to-end pipeline (offline, fixture cache)

```bash
# Populate a throwaway cache from fixtures, then run fully offline:
scripts/enrich-definitions.py --lang fr \
    --input data/dictionaries/fr-curated.txt \
    --out /tmp/fr-enriched.tsv \
    --cache-dir /tmp/wikt-cache --offline

scripts/prepare-curated.py --lang fr \
    --input /tmp/fr-enriched.tsv \
    --out /tmp/fr-curated.txt \
    --acceptance data/dictionaries/fr.txt
```

Expected:
- exit code 0 for both commands;
- the enrichment report shows `Enriched + Enriched via lemma` ≥ 90% of entries
  (SC-002) when run against the real cache (see scenario 3);
- `prepare-curated.py` reports zero V-D4 errors (no definition contains its word);
- WORD and TIER columns of `/tmp/fr-enriched.tsv` are identical to the input
  curated file (E-01);
- re-running with the same cache produces a byte-identical TSV (E-05):
  `diff <(scripts/enrich-definitions.py ... --offline) /tmp/fr-enriched.tsv` is empty.

## 3. Real enrichment run (maintainer, networked)

```bash
scripts/enrich-definitions.py --lang fr --input data/dictionaries/fr-curated.txt \
    --out /tmp/fr-enriched.tsv          # fetches + populates scripts/.wiktionary-cache/
scripts/enrich-definitions.py --lang en --input data/dictionaries/en-curated.txt \
    --out /tmp/en-enriched.tsv
scripts/prepare-curated.py --lang fr --input /tmp/fr-enriched.tsv \
    --out data/dictionaries/fr-curated.txt --acceptance data/dictionaries/fr.txt --strict
scripts/prepare-curated.py --lang en --input /tmp/en-enriched.tsv \
    --out data/dictionaries/en-curated.txt --acceptance data/dictionaries/en.txt --strict
```

Expected: both curated files regenerated; report ratio ≥ 90% word-specific
definitions per language (SC-002); validator passes with `--strict`.

## 4. Failure safety

```bash
# Simulate source unavailability:
scripts/enrich-definitions.py --lang fr --input data/dictionaries/fr-curated.txt \
    --out /tmp/should-not-exist.tsv --cache-dir /tmp/empty-cache --offline
# then check the real files are untouched:
git status --porcelain data/dictionaries/
```

Expected: fetch failures are counted in the report, fallback definitions are
kept (E-03/E-04), and `data/dictionaries/*-curated.txt` are unmodified.

## 5. Regression: existing suites

```bash
meson setup build && meson test -C build
```

Expected: all existing Vala unit and integration suites pass unchanged (the
runtime is untouched by this feature).

## 6. Manual IHM validation (constitution exception — no automated IHM tests)

1. Build and install (`meson install -C build` or Flatpak/Snap), launch Oxymot.
2. Start a round in each language and each difficulty; verify the definition
   shown on the game page is word-specific (not "Common word." / "Mot courant.")
   for the vast majority of rounds (SC-002/SC-003).
3. Verify no displayed definition contains the target word (read the definition
   before the round ends; the word is revealed at round end — it must not appear
   in the definition text).
4. Verify offline play: disable networking, restart the app, play a round — the
   definition is still displayed (FR-003).
5. Verify round-end display: on win/loss the definition appears with the target
   word; on abandon neither is shown (unchanged behavior, feature 008 R-08).

Record the manual validation results in the feature's tasks.md completion notes.
