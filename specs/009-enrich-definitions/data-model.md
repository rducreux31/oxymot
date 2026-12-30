# Data Model: Enriched Dictionary Definitions

Phase 1 output for feature 009. The runtime data model is **unchanged** (format v2 curated
dictionary, loaded by `liboxymot-dict`); this document describes the maintainer-side
enrichment pipeline data.

## Entities

### CuratedEntry (existing, unchanged)

A line of `data/dictionaries/<lang>-curated.txt` (format v2):

- `word`: normalized A–Z, 7–10 letters (validation V-D2)
- `tier`: `E` | `M` | `H` (validation V-D1)
- `definition`: non-empty text (V-D3) that must not contain `word` as a whole
  normalized token (V-D4)

This feature changes only the **provenance** of `definition` (Wiktionary/Wiktionnaire
instead of placeholder) — the format, loader, and validation rules are untouched.

### EnrichmentInput (per word, derived from the existing curated file)

- `word`: the curated word (read-only)
- `tier`: the curated tier code (read-only, preserved exactly)
- `current_definition`: the definition currently in the file; used as the fallback
  when no qualifying sense is found (FR-004)

### CachedPage (fetch cache record, gitignored)

One JSON file per (language, word) under `scripts/.wiktionary-cache/<lang>/`:

- `word`, `lang`: cache key
- `wikitext`: raw page source returned by the Action API
- `fetched_at`: ISO timestamp of the fetch
- `revision_id`: API revision id when available (provenance)

### CandidateSense (extraction intermediate)

- `raw`: the raw `#` sense line from wikitext
- `cleaned`: text after the R-03 cleaning subset
- `source_word`: the word whose page the sense came from (the word itself, or its
  lemma for inflected forms — R-04)
- `qualifies`: true when `cleaned` is non-empty and no normalized token of `cleaned`
  equals the normalized **target** word (same rule as V-D4, applied during selection)

### EnrichmentReport (script output, stderr)

- per language: counts of `enriched` (word's own page), `enriched_via_lemma`,
  `kept_current` (no qualifying sense — fallback), `fetch_failed`
- total entries processed; non-zero exit if the output TSV could not be written

## Validation rules

Existing rules (unchanged, enforced by `scripts/prepare-curated.py`):
V-D1 format/tier, V-D2 word normalization, V-D3 non-empty definition, V-D4 whole-word
non-containment (+ inflected-form near-miss warnings), V-D5 coverage floor,
V-D6 acceptance-list cross-check.

New enrichment-side rules (enforced by `scripts/enrich-definitions.py`, unit-tested):

- **E-01**: `tier` and `word` of every output row MUST equal the input row's
  (enrichment never alters words or tiers).
- **E-02**: a selected sense MUST satisfy the V-D4 token rule against the target word
  before being emitted (defense in depth; the validator re-checks).
  **Narrowing (implementation, 2026-12-30)**: the enrichment pre-filter also rejects
  senses containing the target word as a **substring** of the normalized definition,
  mirroring the runtime integration test (`test_difficulty_flow.vala`, FR-007:
  `!normalized_def.contains(target)`) — e.g., "Fruit de l'abricotier." is rejected
  for ABRICOT. The validator (V-D4) remains whole-word; the stricter pre-filter is
  compatible with it.
- **E-03**: when no sense qualifies (including via lemma), the output row MUST carry
  the input's `current_definition` (never empty — FR-004).
- **E-04**: on any fetch failure the word falls back per E-03 and the failure is
  counted in the report; the script MUST NOT emit a partial TSV (all-or-nothing write).
- **E-05**: with the same cache contents, repeated runs MUST produce byte-identical
  TSV output (reproducibility, FR-005).

## State transitions

```text
CuratedEntry(definition=placeholder)
  -> enriched (own page sense qualifies)
  -> enriched_via_lemma (inflected form; lemma sense qualifies)
  -> kept_current (no qualifying sense or fetch failed; definition unchanged)
```

Only the definition column transitions; word and tier are invariant (E-01).
