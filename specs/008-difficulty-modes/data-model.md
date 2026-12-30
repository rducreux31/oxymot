# Data Model: Difficulty Modes & Curated Dictionary

**Date**: 2026-12-30
**Feature**: `008-difficulty-modes`
**Implements**: FR-001…FR-014; research R-01…R-11.

## Entities

### DifficultyLevel (new, `src/dict/difficulty.vala`)

Classification of a word by frequency in its language.

| Field | Type | Rules |
|-------|------|-------|
| value | enum `EASY \| MEDIUM \| HARD` | exactly one per dictionary entry (FR-010) |
| gsettings_string | `"easy" \| "medium" \| "hard"` | bidirectional mapping; unknown string → error, never silent fallback |
| file_code | `E \| M \| H` | single-character code in format v2 files (R-01) |

Semantics (FR-003): EASY = most frequent words of the language; MEDIUM = less frequent; HARD = sustained, rare words. Assigned at preparation time (R-03); the runtime only reads the assignment.

### DictionaryEntry (new, curated dictionary)

One curated word with its definition.

| Field | Type | Rules |
|-------|------|-------|
| word | string | normalized: uppercase A–Z only, accents stripped, 7–10 letters (FR-009); unique per language |
| language | `Oxymot.Dict.Language` | `fr` or `en` |
| tier | DifficultyLevel | exactly one (FR-010) |
| definition | string | non-empty (FR-006), in the entry's language, original script preserved for display; MUST NOT contain `word` as a whole word after normalization (FR-007, rule in R-02) |
| length | int | derived from `word` (7–10) |

### CuratedDictionary (new, `liboxymot-dict`)

Loader and query interface for one language's format-v2 file (R-01, R-07).

| Member | Rules |
|--------|-------|
| `format_version` | must equal 2 (`# oxymot-dictionary-format: 2` header); other versions → `BAD_FORMAT` |
| `entries` | word → (tier, definition); built at load; malformed lines counted, not silently accepted |
| `by_length_tier` | (length, tier) → word list; used for uniform random target draw |
| `pick_target(length, tier)` | throws `NO_WORDS_FOR_LENGTH_TIER` if the cell is empty (prevented at preparation time by SC-003 validation) |
| `definition_of(word)` | returns the definition; throws if word not curated |
| `contains(word)` | curated membership (used by `Round.with_target` validation) |

### Dictionary (existing, role narrowed)

The v1 loader is unchanged code-wise; its role becomes **guess acceptance only** (FR-008, user-confirmed, R-05). Target selection no longer uses it.

### RoundSettings (extended)

| Field | Type | Rules |
|-------|------|-------|
| language | Language | existing; locked mid-round |
| word_length | int | existing 7–10; locked mid-round |
| difficulty | DifficultyLevel | NEW (FR-001, FR-002); persisted via GSettings key `difficulty`, default `MEDIUM`; captured once at round construction; locked mid-round (FR-004) |

### Round (extended, `liboxymot-core`)

| Change | Rules |
|--------|-------|
| constructor | gains `difficulty`; target = `curated.pick_target(word_length, difficulty)` (FR-011) |
| `with_target` (test constructor) | additionally validates the deterministic target is a curated entry for (language, length, difficulty) |
| `submit_guess` | membership check unchanged, but against the v1 acceptance `Dictionary` (FR-008) |
| definition exposure | from round start the UI may query `curated.definition_of(target)` and display it on the game page throughout the round (FR-012, user-confirmed 2026-12-30); on WIN/LOST the end dialog shows it with the target word; on ABANDONED the end dialog exposes neither target nor definition (R-08) |

## Validation Rules (preparation time, `scripts/prepare-curated.py`)

Enforced per file before bundling; failure blocks the build of the data file (SC-002):

1. **V-D1 (format)**: header `# oxymot-dictionary-format: 2`; every non-comment line has exactly 3 tab-separated fields; tier code in {E, M, H}.
2. **V-D2 (word)**: normalized form is pure A–Z, 7–10 letters; no duplicates (FR-009).
3. **V-D3 (definition)**: non-empty (FR-006).
4. **V-D4 (non-containment)**: no whole-word token of the normalized definition equals the normalized word (FR-007, R-02). Inflected-form near-misses are reported as warnings for maintainer review — gameplay-critical since the definition is visible during the round (FR-012).
5. **V-D5 (coverage)**: ≥50 entries per (language, tier, length) cell — 2 languages × 3 tiers × 4 lengths = 24 cells, ≥1200 entries total (SC-003). Without `--strict` this floor is reported as a warning only; with `--strict` (the mode used for bundling and release validation) it is an error and the file is not bundled.
6. **V-D6 (acceptance cross-check)**: every curated word MUST also exist in the v1 acceptance list for the same language (a player must be able to type the target word as a guess).

## State Transitions

```text
Settings.difficulty:  any value  --(round starts)-->  captured into Round (immutable for the round)
                      Round in progress --(UI exposes no settings controls)--> locked (FR-004)
                      Round ends --> settings editable again

Round target:         constructed from curated (language, length, tier) cell; never changes
                      during the round; definition retrievable from round start (displayed
                      during play) and shown at round end on WIN/LOST.
```

## Relationships

```text
Language 1───* DictionaryEntry (curated, format v2) ───1 DifficultyLevel
Language 1───1 Dictionary (v1 acceptance list)                   ▲
Language 1───1 CuratedDictionary (loads the v2 file) ────────────┘ (tier per entry)
RoundSettings 1───1 Round ───* Guess (validated against v1 acceptance list)
Round ───1 CuratedDictionary (target draw + end-of-round definition lookup)
```
