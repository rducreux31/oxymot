# Contract: `scripts/enrich-definitions.py`

Maintainer-side CLI contract for the enrichment script (feature 009). This is a
build-time maintainer tool, not a player interface (constitution II).

## Invocation

```bash
scripts/enrich-definitions.py \
    --lang {fr|en} \
    --input data/dictionaries/<lang>-curated.txt \
    --out <raw-output.tsv> \
    [--cache-dir scripts/.wiktionary-cache] \
    [--offline | --refresh]
```

## Arguments

| Argument | Required | Meaning |
|----------|----------|---------|
| `--lang` | yes | Target language: `fr` (Wiktionnaire, fr.wiktionary.org) or `en` (Wiktionary, en.wiktionary.org). |
| `--input` | yes | Existing curated dictionary, format v2. WORD and TIER are preserved exactly; the definition column is the fallback. |
| `--out` | yes | Path of the raw TSV to write (`WORD<TAB>TIER<TAB>definition`, no header). Written only on complete success (all-or-nothing, E-04). |
| `--cache-dir` | no | Wickitext cache directory (default `scripts/.wiktionary-cache`). Gitignored. |
| `--offline` | no | Cache-only mode: no network requests; a cache miss counts as a fetch failure. |
| `--refresh` | no | Ignore cached pages and refetch everything. Mutually exclusive with `--offline`. |
| `--overrides` | no | Maintainer override file (`WORD<TAB>definition`, `#` comments). Project-owned definitions applied after sense selection (they win even over fetch failures); each override must satisfy the non-containment rules (whole-word AND substring) or it is rejected with a warning. |

## Behavior

1. Read `--input` (format v2; comment lines starting with `#` ignored).
2. For each entry, in file order, sequentially:
   - obtain the word's wikitext from cache or the Action API
     (`action=parse&page=<word>&prop=wikitext&format=json&formatversion=2`,
     descriptive `User-Agent`, `maxlag`, `Retry-After` honored on 429);
   - extract candidate senses per the documented wikitext subset
     (research R-03); if the entry is an inflection-of form, also fetch the lemma
     and add its senses as candidates (R-04);
   - select the first candidate that satisfies the V-D4 token rule against the
     target word (E-02);
   - if none qualifies or the fetch failed, keep the input definition (E-03) and
     count the outcome.
3. Write the raw TSV to `--out` and print the enrichment report to stderr.

## Output format

Raw TSV, one line per input entry, in input order, preceded by the format v2
header so the file can be fed directly to `scripts/prepare-curated.py`:

```text
# oxymot-dictionary-format: 2
# enriched from Wiktionary — see NOTICE.md for attribution
WORD<TAB>TIER<TAB>definition
```

This file is the `--input` of `scripts/prepare-curated.py`, which
remains the sole validator (V-D1..V-D6) and writer of the curated dictionary.

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | TSV written; report printed (fallbacks/fetch failures may still have occurred — see report counts). |
| 1 | Usage error, unreadable `--input`, or the TSV could not be written (no partial output). |
| 2 | Invalid format of the `--input` curated file (not format v2). |

## Stats report (stderr)

```text
=== Enrichment Report: <lang> ===
Entries processed:        N
Enriched (own page):      N
Enriched via lemma:      N
Kept current definition:  N   (no qualifying sense)
Fetch failed:             N   (kept current definition)
```

`Enriched + Enriched via lemma` over `Entries processed` is the word-specific
definitions ratio tracked by SC-002 (target ≥ 90%).

## Guarantees

- WORD and TIER are never modified (E-01).
- No emitted definition contains its target word as a whole normalized token (E-02,
  re-checked by the validator as V-D4).
- No definition is ever empty (E-03).
- Same cache contents ⇒ byte-identical output (E-05).
- Network unavailability never corrupts or truncates existing files (E-04).
