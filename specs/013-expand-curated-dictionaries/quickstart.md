# Quickstart: Expand Curated Dictionaries

Validation guide for feature 013. Proves the expanded dictionaries work end-to-end.

## Prerequisites

- Python 3 (stdlib only)
- Existing build environment (`meson`, Vala toolchain) for regression tests
- Frequency list files present in `scripts/frequency-lists/` (committed to git)

## Step 1: Prepare frequency lists (one-time, maintainer)

```bash
# French: extract from Lexique383
# (Download Lexique383 from http://www.lexique.org, extract ortho + freq columns)
# Result: scripts/frequency-lists/fr-lexique383.txt  (WORD<TAB>RANK)

# English: download from FrequencyWords
curl -sL https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/en/en_50k.txt \
  -o /tmp/en-frequency-raw.txt
# Normalize, filter to 7-10 letters, re-rank, save as:
# scripts/frequency-lists/en-frequency.txt  (WORD<TAB>RANK)
```

## Step 2: Run the expansion script

```bash
# French
scripts/expand-curated.py --lang fr \
    --acceptance data/dictionaries/fr.txt \
    --frequency scripts/frequency-lists/fr-lexique383.txt \
    --existing data/dictionaries/fr-curated.txt \
    --cell-target 50 \
    --out /tmp/fr-expanded.tsv

# English
scripts/expand-curated.py --lang en \
    --acceptance data/dictionaries/en.txt \
    --frequency scripts/frequency-lists/en-frequency.txt \
    --existing data/dictionaries/en-curated.txt \
    --cell-target 50 \
    --out /tmp/en-expanded.tsv
```

**Expected**: raw TSV files written to `/tmp/`, stats report on stderr showing 600+ entries per language, per-cell fill counts, and definition enrichment stats.

## Step 3: Validate and write curated files

```bash
# French
scripts/prepare-curated.py --lang fr \
    --input /tmp/fr-expanded.tsv \
    --out data/dictionaries/fr-curated.txt \
    --acceptance data/dictionaries/fr.txt \
    --strict

# English
scripts/prepare-curated.py --lang en \
    --input /tmp/en-expanded.tsv \
    --out data/dictionaries/en-curated.txt \
    --acceptance data/dictionaries/en.txt \
    --strict
```

**Expected**: validation passes (V-D1..V-D6), curated files updated with 600+ entries each.

## Step 4: Verify entry counts and distribution

```bash
# Count entries per language
wc -l data/dictionaries/fr-curated.txt data/dictionaries/en-curated.txt

# Check tier distribution (expect ≥150 per tier; ~240 with default cell-target 50)
awk -F'\t' '!/^#/ {print $2}' data/dictionaries/fr-curated.txt | sort | uniq -c
awk -F'\t' '!/^#/ {print $2}' data/dictionaries/en-curated.txt | sort | uniq -c

# Check length distribution (expect all lengths 7-10 in each tier)
awk -F'\t' '!/^#/ {print $2, length($1)}' data/dictionaries/fr-curated.txt | sort | uniq -c
```

**Expected**: ≥600 entries per language; ≥150 per tier; all lengths 7–10 represented in every tier.

## Step 5: Run automated tests

```bash
# Python unit tests (selection, tier assignment, pipeline)
cd scripts && python3 -m unittest discover -s tests -p 'test_expand_*.py' -v

# Vala regression tests (runtime unchanged)
meson test -C build
```

**Expected**: all tests pass. No Vala test failures (runtime code unchanged).

## Step 6: Manual smoke test (optional supplement)

1. Build and run the application: `meson compile -C build && ./build/src/oxymot`
2. Start a round in French at each difficulty (Easy/Medium/Hard).
3. Confirm target words are drawn from the expanded pool (more variety than before).
4. Confirm definitions are displayed and do not contain the target word.
5. Repeat in English.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `V-D5 coverage` error from `prepare-curated.py` | A (tier, length) cell has <10 entries | Check frequency list coverage; adjust `--cell-target` or add tier overrides |
| Many `fetch-failed` in stats | Network issue or Wiktionary rate limiting | Re-run with `--offline` if cache is warm, or wait and retry |
| `V-D6 acceptance` error | A selected word is not in the acceptance dictionary | Bug in selection logic; report as issue |
| Definitions contain target word | V-D4 violation | The validator rejects these; check `enrich-definitions.py` filter logic |
