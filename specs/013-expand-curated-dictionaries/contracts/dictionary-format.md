# Contract: Dictionary Format v2 (unchanged)

Reference for the curated dictionary file format. **No changes in this feature.**

## Format

```
# oxymot-dictionary-format: 2
# <language> curated dictionary — see NOTICE.md for attribution
# Format: WORD<TAB>TIER<TAB>definition (E/M/H)
WORD1	E	Definition text here.
WORD2	M	Another definition.
```

- **Header**: first line MUST be `# oxymot-dictionary-format: 2`.
- **Comments**: lines starting with `#` are ignored.
- **Entries**: `WORD<TAB>TIER<TAB>definition`, tab-separated, exactly 3 fields.
- **Word**: normalized (NFD, strip combining marks, uppercase), pure A-Z, 7–10 letters.
- **Tier**: single character `E` (Easy), `M` (Medium), `H` (Hard).
- **Definition**: non-empty, original script (accents, punctuation preserved). Must not contain the target word as a whole token (case/accent-insensitive, V-D4).
- **Sorting**: entries sorted by word in byte order.

## Validation

Enforced by `scripts/prepare-curated.py` (V-D1..V-D6) and at runtime by `CuratedDictionary` (`src/dict/curated-dictionary.vala`).

See [../data-model.md](../data-model.md) for the full validation rule table.
