# Contract: Frequency Lists

Sources, formats, and licenses for the frequency-ranked word lists used in tier assignment.

## French: Lexique383

- **Source**: Lexique 3.83 (http://www.lexique.org)
- **File**: `scripts/frequency-lists/fr-lexique383.txt`
- **Format**: `WORD<TAB>RANK` per line (normalized word, frequency rank; 1 = most frequent)
- **License**: CC BY-SA 4.0
- **Attribution**: "French frequency data from Lexique 3.83 (http://www.lexique.org), CC BY-SA 4.0"
- **Preparation**: Extract the `ortho` (orthographic form) and frequency rank columns from the Lexique383 table; normalize words (NFD, strip marks, uppercase); keep only words of 7–10 letters; sort by rank.

## English: OpenSubtitles Frequency Words

- **Source**: FrequencyWords repository (https://github.com/hermitdave/FrequencyWords), derived from the OpenSubtitles corpus
- **File**: `scripts/frequency-lists/en-frequency.txt`
- **Format**: `WORD<TAB>RANK` per line (normalized word, frequency rank; 1 = most frequent)
- **License**: MIT (repository); underlying corpus CC BY-SA 4.0
- **Attribution**: "English frequency data derived from OpenSubtitles via hermitdave/FrequencyWords (MIT)"
- **Preparation**: Download `en_50k.txt` (or equivalent); normalize words; keep only words of 7–10 letters present in `en.txt`; re-rank sequentially; save as `WORD<TAB>RANK`.

## Common Requirements

- Both files are **committed to git** (research R-08) for reproducible regeneration.
- Both are **maintainer inputs**, not runtime dependencies. The application never reads them.
- Words in the frequency list that do not appear in the acceptance dictionary are ignored during selection.
- The frequency list MUST cover enough 7–10 letter words to fill all (tier, length) cells to the target (50/cell). If coverage is insufficient, the shortfall is reported as a warning.
