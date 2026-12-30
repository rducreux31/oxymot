# Contract: `scripts/expand-curated.py`

CLI contract for the maintainer build-time tool that expands curated dictionaries.

## Synopsis

```bash
scripts/expand-curated.py --lang <fr|en> \
    --acceptance data/dictionaries/<lang>.txt \
    --frequency scripts/frequency-lists/<lang>-<source>.txt \
    --existing data/dictionaries/<lang>-curated.txt \
    --out <raw.tsv> \
    [--tier-overrides scripts/tier-overrides-<lang>.tsv] \
    [--cache-dir scripts/.wiktionary-cache] \
    [--offline | --refresh] \
    [--cell-target 50]
```

## Arguments

| Argument | Required | Description |
|----------|----------|-------------|
| `--lang` | Yes | Language code: `fr` or `en` |
| `--acceptance` | Yes | Path to the v1 full acceptance dictionary (`fr.txt` / `en.txt`) |
| `--frequency` | Yes | Path to the frequency-ranked word list (word<TAB>rank per line) |
| `--existing` | Yes | Path to the current curated v2 file (for preservation, FR-010) |
| `--out` | Yes | Output path for the raw TSV (WORD<TAB>TIER<TAB>definition) |
| `--tier-overrides` | No | Path to tier override TSV (WORD<TAB>TIER); default: none |
| `--cache-dir` | No | Wiktionary cache directory; default: `scripts/.wiktionary-cache` |
| `--offline` | No | Use cache only; a cache miss is a fetch failure (word keeps existing definition or is skipped) |
| `--refresh` | No | Ignore cache, refetch all definitions |
| `--cell-target` | No | Target entries per (tier, length) cell; default: 50 (12 cells × 50 = 600 new entries per language, FR-001/FR-002) |

## Behavior

1. **Load** the acceptance dictionary, frequency list, and existing curated file.
2. **Select** candidate words: intersection of acceptance dictionary and frequency list, excluding words already in the existing curated file.
3. **Assign tiers** to new candidates by frequency rank thirds within the candidate pool. Apply tier overrides. Preserve existing entries with their current tiers.
4. **Sample** per (tier, length) cell: take the most frequent words first until `--cell-target` is reached per cell. Always include all existing entries.
5. **Fetch definitions** for new words from Wiktionary/Wiktionnaire (reusing `enrich-definitions.py` extraction pipeline and cache). Existing words keep their current definitions.
6. **Emit** raw TSV to `--out` with all entries (existing + new), plus a stats report to stderr.

## Output

- **Raw TSV** (`--out`): `WORD<TAB>TIER<TAB>definition` per line, sorted by word in byte order. Comments (`#` lines) allowed.
- **Stats report** (stderr): counts per language — existing preserved, new added, definitions enriched / lemma-fallback / kept-current / fetch-failed, per-cell fill counts, warnings for underfilled cells.

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Success; raw TSV written |
| 1 | Error (invalid arguments, missing input files, validation failure); no output written |
| 2 | Partial success (some definitions could not be fetched); raw TSV written with fallbacks; warnings in stats |

## Guarantees

- The script NEVER writes to `data/dictionaries/<lang>-curated.txt` directly. The raw TSV is validated and written by `scripts/prepare-curated.py` (unchanged).
- On any error, the script leaves all existing files untouched.
- Re-running with the same inputs and cache yields byte-identical output (reproducibility, FR-007).
- Every emitted definition passes the V-D4 non-containment rule (pre-filtered; re-validated by `prepare-curated.py`).
- With the default `--cell-target 50`, the output reaches ≥600 entries per language and ≥150 per tier (FR-001..FR-003), subject to frequency-list coverage; shortfalls are reported as warnings.
