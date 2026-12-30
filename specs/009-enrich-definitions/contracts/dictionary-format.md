# Contract: Curated dictionary format (v2) — definition column semantics

Feature 009 does **not** change the curated dictionary format. The format is defined
in `specs/008-difficulty-modes/contracts/dictionary-format.md` and enforced by
`scripts/prepare-curated.py` (V-D1..V-D6). This contract records only what changes
about the **meaning** of the definition column.

## Unchanged

- Header `# oxymot-dictionary-format: 2`; comment lines start with `#`.
- Entry lines: `WORD<TAB>TIER<TAB>definition`, sorted by word in byte order.
- WORD: normalized A–Z, 7–10 letters; TIER: `E`/`M`/`H`.
- V-D4: no whole-word token of the normalized definition may equal the word.
- Files bundled via GResource as `/org/oxymot/dictionaries/<lang>-curated.txt`;
  loaded by `liboxymot-dict` `CuratedDictionary` (`definition_of(word)`).

## Changed (definition provenance)

- The definition column SHOULD now contain a word-specific definition sourced from
  Wiktionary (en) / Wiktionnaire (fr), retrieved at dictionary-generation time by
  `scripts/enrich-definitions.py` (see `enrich-script.md`).
- Entries for which no qualifying sense was found keep their previous definition
  (fallback, FR-004) — consumers MUST NOT assume every definition is sourced.
- Definitions are clean plain text: no wikitext markup, no templates, no links
  (cleaned per research R-03 before validation).
- Licensing: sourced definitions are CC BY-SA 4.0 content; attribution and
  share-alike terms are recorded in `data/dictionaries/NOTICE.md` (see
  `attribution.md`). The derived curated files are redistributed under CC BY-SA 4.0.

## Consumer impact

None. `CuratedDictionary.definition_of(word)` and all UI display paths are
unchanged; only the bundled data content is regenerated.
