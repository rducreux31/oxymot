# Contract: Dictionary File Formats (v1 acceptance + v2 curated)

**Date**: 2026-12-30
**Feature**: `008-difficulty-modes`
**Implements**: FR-005…FR-010, FR-014; research R-01, R-02, R-05; data-model V-D1…V-D6.
**Supersedes**: extends `specs/001-oxymot-game/contracts/dictionary-format.md` (v1 unchanged, role narrowed).

## Files

| Language | File | Format | Role | Source | License |
|----------|------|--------|------|--------|---------|
| French (`fr`) | `data/dictionaries/fr.txt` | v1 | **Guess acceptance only** | Dicollecte « Classique » v7.7 via the LibreOffice/dictionaries mirror (`fr_FR/dictionaries/fr.dic` + `fr.aff`, hunspell-expanded at preparation time — research R-12) | **MPL 2.0** |
| English (`en`) | `data/dictionaries/en.txt` | v1 (unchanged) | **Guess acceptance only** | dwyl/english-words | Unlicense |
| French (`fr`) | `data/dictionaries/fr-curated.txt` | **v2 (new)** | **Target words + definitions** | project-curated; definitions bootstrapped from Wiktionary | see NOTICE.md (CC BY-SA 4.0 attribution) |
| English (`en`) | `data/dictionaries/en-curated.txt` | **v2 (new)** | **Target words + definitions** | project-curated; definitions bootstrapped from Wiktionary | see NOTICE.md (CC BY-SA 4.0 attribution) |

Attribution and license texts ship in `data/dictionaries/NOTICE.md` (MPL 2.0 for the French v1 list — Dicollecte via the LibreOffice/dictionaries mirror, replacing the development-only GPL-3.0 LouanBen/wordle-fr list, FR-015/R-12; CC BY-SA 4.0 for frequency lists and Wiktionary-derived definitions).

## Format specification — version 2 (curated)

1. **Encoding**: UTF-8, LF line endings.
2. **Header**: first line exactly `# oxymot-dictionary-format: 2`. Lines starting with `#` are comments and ignored.
3. **One entry per line**, exactly three **tab-separated** fields:
   ```
   WORD<TAB>TIER<TAB>definition
   ```
   Tab is used because it cannot appear in a normalized word and needs no escaping in definitions.
4. **WORD**: uppercase **A–Z only**, accents stripped (NFD + remove combining marks), **7–10 letters**, unique within the file. Same normalization as player input at runtime.
5. **TIER**: exactly one of `E` (Easy — most frequent words), `M` (Medium — less frequent), `H` (Hard — sustained, rare). Assigned at preparation time from frequency-ranked lists with maintainer overrides (research R-03).
6. **definition**: non-empty, in the entry's language, original script preserved (accents and punctuation kept — it is displayed to the player). **MUST NOT contain the WORD as a whole word** after normalization (NFD, strip marks, uppercase, tokenize on non-A–Z): any token equal to WORD rejects the entry (FR-007, research R-02). Inflected forms (plurals, conjugations) are reported as warnings for maintainer review.
7. **Ordering**: entries sorted by WORD ascending (byte order / C locale) — deterministic diffs and review.
8. **Coverage floor**: ≥50 entries per (tier, word-length) cell, i.e. ≥600 entries per language file (SC-003).
9. **Cross-check**: every curated WORD MUST exist in the same language's v1 acceptance file (a player must be able to submit the target as a guess).
10. **Resource path**: bundled via GResource as `/org/oxymot/dictionaries/<lang>-curated.txt`.

## Example excerpt

```text
# oxymot-dictionary-format: 2
# French curated dictionary — definitions: Wiktionary (CC BY-SA 4.0), see NOTICE.md
# Normalized words: uppercase, accents stripped, 7-10 letters
ABRICOT	E	Fruit comestible à noyau, à chair orange.
ELEPHANT	M	Grand mammifère gris au long trompe.
XYLOPHAGE	H	Qui se nourrit de bois.
```

(Illustrative only — the `ELEPHANT` definition above intentionally violates FR-007 and would be rejected by validation.)

## Format specification — version 1 (acceptance lists)

Unchanged from `specs/001-oxymot-game/contracts/dictionary-format.md`: header `# oxymot-dictionary-format: 1`, one normalized word per line, 7–10 letters, sorted. **Role change only**: v1 files are no longer a source of target words; they validate player guesses (FR-008, user-confirmed). **Source change (French only, R-12/FR-015, executed 2026-12-30)**: `fr.txt` was regenerated from the MPL 2.0 Dicollecte « Classique » v7.7 dictionary mirrored in `LibreOffice/dictionaries`. The dictionary uses `FLAG long`, which `unmunch` does not support; expansion was done as a superset (affix rules without conditions, depth ≤ 3) filtered through the reference Hunspell engine (`hunspell -G`), keeping only engine-accepted forms, then passed through the unchanged `scripts/prepare-dictionaries` pipeline. Result: 200 456 words. The previous GPL-3.0 source (LouanBen/wordle-fr) is dropped; `en.txt` is unchanged (dwyl/english-words, Unlicense).

## Runtime contract

- `Oxymot.Dict.Dictionary` (v1 loader): unchanged API; used for guess membership.
- `Oxymot.Dict.CuratedDictionary` (new, v2 loader): `pick_target(length, tier)` (throws `NO_WORDS_FOR_LENGTH_TIER` on an empty cell), `definition_of(word)`, `contains(word)`, `format_version`, entry counts. Unknown format version → `BAD_FORMAT`.
- Both load from GResource at startup; load failures are structured-logged without any word or definition content (FR-013).

## Preparation pipeline (build-time, maintainer-only)

- `scripts/prepare-dictionaries` — unchanged pipeline; regenerates v1 acceptance lists. French source (R-12, executed 2026-12-30): fetch `fr.dic`/`fr.aff` from `https://raw.githubusercontent.com/LibreOffice/dictionaries/master/fr_FR/dictionaries/`, generate candidate forms (superset: PFX/SFX rules without conditions, depth ≤ 3), filter through the reference Hunspell engine (`hunspell -G`, batch mode) keeping only accepted forms, then run the pipeline with `--source-note "French dictionary - Dicollecte Classique 7.7 via LibreOffice/dictionaries mirror (engine-verified expansion)" --license "MPL 2.0"`. Note: `unmunch` is NOT usable here (the dictionary uses `FLAG long`).
- `scripts/prepare-curated.py` — NEW; builds and validates v2 files (rules V-D1…V-D6 in [data-model.md](../data-model.md)): format, normalization, tier codes, definition presence, whole-word non-containment, coverage floor, acceptance cross-check. A file failing validation is not bundled.
