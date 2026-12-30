# Contract: Attribution (NOTICE.md)

Requirements for `data/dictionaries/NOTICE.md` once definitions are sourced from
Wiktionary/Wiktionnaire (feature 009, FR-006; research R-02).

## Required content

A new section per language, added alongside the existing word-list attributions:

```markdown
## Definitions (<lang>)

- **Content**: definitions in `<lang>-curated.txt` are sourced from
  <Wiktionary|Wiktionnaire> (<https://<lang>.wiktionary.org>), retrieved on
  <YYYY-MM-DD> via the MediaWiki Action API.
- **License**: **CC BY-SA 4.0**
  (<https://creativecommons.org/licenses/by-sa/4.0/>).
  The derived curated dictionary files are distributed under the same license
  (share-alike). Attribution: "Based on Wiktionary content as of <YYYY-MM-DD>,
  CC BY-SA 4.0".
- **Cleaning**: definitions were extracted and cleaned from page wikitext
  (templates, links, and markup removed); no endorsement by the Wiktionary
  community is implied.
```

## Rules

- The retrieval date MUST match the actual fetch date recorded in the enrichment
  cache/report for the regenerated file.
- NOTICE.md ships with the application (it already does); the attribution MUST
  remain present in all redistributions of the curated files (Snap, Flatpak,
  source tarballs).
- If a future regeneration mixes sources, each source gets its own section; the
  share-alike note applies to the derived files as a whole.
