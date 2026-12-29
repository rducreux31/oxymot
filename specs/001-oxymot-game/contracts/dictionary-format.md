# Contract: Dictionary File Format

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Implements**: FR-009, FR-010, FR-011, FR-013; constitution VI (versioned formats).

## Files

| Language | File | Source | License |
|----------|------|--------|---------|
| French (`fr`) | `data/dictionaries/fr.txt` | Dicollecte Hunspell dictionary, filtered + normalized | MPL 2.0 |
| English (`en`) | `data/dictionaries/en.txt` | dwyl/english-words, filtered + normalized | Unlicense |

Attribution and license texts ship in `data/dictionaries/NOTICE.md` (required by MPL 2.0 for the French list).

## Format specification — version 1

1. **Encoding**: UTF-8, LF line endings.
2. **Header**: first line exactly `# oxymot-dictionary-format: 1` (format version, constitution VI). Lines starting with `#` are comments and ignored.
3. **One word per line**: no spaces, no punctuation.
4. **Character set**: uppercase **A–Z only**. All words are accent-normalized (NFD + strip combining marks) and uppercased at preparation time — the same normalization applied to player input at runtime (FR-013, research R-04).
5. **Length**: only words of **7–10 letters** are included (FR-001).
6. **Uniqueness**: no duplicate lines.
7. **Ordering**: sorted ascending (byte order / C locale) — allows deterministic diffs and review.
8. **Resource path**: bundled via GResource as `/org/oxymot/dictionaries/<lang>.txt` (see `data/oxymot.gresource.xml`).

## Example excerpt

```text
# oxymot-dictionary-format: 1
# French dictionary — derived from Dicollecte (MPL 2.0)
# Normalized: uppercase, accents stripped, 7-10 letters
ABRICOT
ABRICOTS
ELEPHANT
...
```

## Preparation pipeline (build-time, not runtime)

```text
source dictionary (Dicollecte / dwyl)
  → filter: alphabetic words only
  → normalize: NFD, strip combining marks, uppercase
  → filter: length 7–10
  → dedupe + sort
  → emit fr.txt / en.txt with header
```

This pipeline is implemented as a maintainer script (task in `tasks.md`); the app itself only **reads** the derived files.

## Runtime loading rules

- Loaded from GResource at startup (research R-05, R-07).
- Load failure (missing resource, bad header) is **fatal**: emit a structured error log and let the application handle the failure.
- Malformed individual lines are skipped with a structured warning log; the valid word count is logged (constitution V).
- Membership tests use a hash set (O(1) average); target selection uses per-length lists.

## Integration test targets (constitution IV)

1. Both bundled files parse without errors; header version == 1.
2. Every line matches `^[A-Z]{7,10}$`.
3. No duplicates; lists sorted.
4. `fr.txt` and `en.txt` each contain a non-empty list for every length 7–10 (otherwise `pick` exit code 4 would be reachable in production).
