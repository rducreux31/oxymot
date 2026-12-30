# Research: Enriched Dictionary Definitions

Phase 0 output for feature 009. All unknowns from the Technical Context are resolved below.

## R-01: Wiktionary access pattern

- **Decision**: Use the MediaWiki Action API: `GET https://<lang>.wiktionary.org/w/api.php?action=parse&page=<WORD>&prop=wikitext&format=json&formatversion=2` (`<lang>` = `en` for Wiktionary, `fr` for Wiktionnaire). Requests are made **sequentially** (never parallel), with a descriptive `User-Agent` header of the form `OxymotDictEnrich/1.5 (https://github.com/<org>/oxymot; maintainer contact)`, and `Retry-After` is respected on HTTP 429. The `maxlag` parameter is passed on each request.
- **Rationale**: The Action API is the stable, documented interface; `prop=wikitext` returns the raw source needed for sense extraction. Unauthenticated limits (~200 req/min with a compliant User-Agent) are far above the ~250 sequential requests this pipeline makes. A compliant User-Agent is mandatory per Wikimedia API etiquette; unidentified clients risk throttling or blocks.
- **Alternatives considered**: (a) REST API `/page/html` — returns rendered HTML, harder to extract clean sense text and more payload; (b) dumps (`enwiktionary-latest-pages-articles.xml.bz2`, multi-GB) — overkill for ~250 words and a heavy maintainer download; (c) third-party dictionary APIs — licensing and coverage unclear. Action API wins on simplicity and license clarity.

## R-02: License terms

- **Decision**: Wiktionary/Wiktionnaire text is **CC BY-SA 4.0** (Wikimedia projects moved from CC BY-SA 3.0 to 4.0 in June 2023; older revisions may remain under 3.0, but content fetched today is offered under 4.0). `data/dictionaries/NOTICE.md` MUST state: source (Wiktionary/Wiktionnaire), retrieval date, license (CC BY-SA 4.0 with link), and that the derived curated dictionary files are distributed under the same license (share-alike). The application must remain compatible with redistributing these files (already the case: NOTICE.md ships with the app).
- **Rationale**: Verified against Wiktionary:Copyrights and the Creative Commons announcement of the Wikimedia license upgrade. Feature 008's research (R-04) already recorded CC BY-SA 4.0 as the expected terms; this confirms them.
- **Alternatives considered**: public-domain sources (e.g., old Webster's) — rejected by the user in spec clarification Q1 (Wiktionary chosen for coverage).

## R-03: Wikitext extraction subset

- **Decision**: Parse a documented subset of Wiktionary wikitext with stdlib string handling (no full wikitext parser):
  1. Isolate the target language section: level-2 heading `==English==` (en) or `== {{langue|fr}} ==` (fr), up to the next level-2 heading.
  2. Within it, iterate level-3 POS sections (`===Noun===`, `=== {{S|nom|fr}} ===`, etc.).
  3. Collect sense lines: lines starting with `#` (single `#` = top-level sense; `##` subsenses are flattened into their parent and also collected, in document order).
  4. Clean each sense: strip HTML comments `<!-- -->`; strip `<ref>...</ref>` and `<ref .../>`; strip templates `{{...}}` (nested braces counted) **except** inflection-of templates handled per R-04; convert wikilinks `[[a|b]]` → `b`, `[[a]]` → `a`; strip external links `[http://x text]` → `text`; remove italic/bold markup `''`/`'''`; collapse whitespace; drop senses that are empty after cleaning.
- **Rationale**: The first top-level senses of the first POS sections are the common-case definitions players need; a full wikitext parser (mwparserfromhell) would add a dependency for marginal gain on a maintainer-only tool (constitution VII). The subset is unit-tested against fixture pages so its limits are explicit and regression-checked.
- **Alternatives considered**: mwparserfromhell (rejected, R-07); rendered-HTML extraction (rejected, R-01); taking only the very first sense (rejected — the first sense may contain the target word or be a usage note; candidates are tried in order until one qualifies).

## R-04: Inflected forms and lemmas

- **Decision**: Many curated entries are inflected forms (plurals, conjugations) whose Wiktionary entry is a single line built from an inflection-of template (e.g., `{{plural of|en|small}}`, `{{inflection of|fr|...}}`) or a "X of Y" line. When the extracted senses for a word are empty or all come from such a line, the script extracts the lemma from the inflection-of template/line, fetches the lemma's page (same cache mechanism), and uses the lemma's candidate senses as candidates for the inflected word. The non-containment filter (V-D4 rule) is still applied against the **inflected** word, and the existing validator additionally warns on inflected-form near-misses.
- **Rationale**: Without lemma fallback, a large share of curated entries (the dictionaries contain many inflected forms) would keep placeholder definitions, jeopardizing SC-002 (≥90% word-specific definitions). The lemma's primary sense describes the shared meaning and almost never contains the inflected form as a whole word.
- **Alternatives considered**: skipping inflected forms entirely (rejected — too many fallbacks); generating definitions by string manipulation (rejected — error-prone, poor quality).

## R-05: Caching, reproducibility, and failure handling

- **Decision**: Every fetched wikitext page is stored in a maintainer-local cache `scripts/.wiktionary-cache/<lang>/<WORD>.wiki.json` (JSON: word, language, wikitext, fetched-at timestamp, API revision id when available). The directory is gitignored. The script supports `--offline` (cache only; a cache miss is a fetch failure) and `--refresh` (ignore cache, refetch). If a fetch fails (network error, HTTP error after retries, missing page), the word keeps its current definition and the failure is counted in the stats report; the script never writes partial output — the raw TSV is written to the `--out` path only at the end, and the curated file is replaced only by the existing validator on success (atomic temp-file + rename already implied by the validate-then-write flow). Re-running with the same cache yields byte-identical output (reproducibility, FR-005).
- **Rationale**: FR-005 requires reproducible regeneration and untouched files on source unavailability; a cache makes regeneration independent of network state and Wiktionary edits, and makes tests hermetic.
- **Alternatives considered**: committing the cache to git (rejected — repository bloat and license hygiene; the derived definitions are committed instead); no cache (rejected — non-reproducible, network-dependent tests).

## R-06: Pipeline shape

- **Decision**: Two steps, reusing existing tooling:
  1. `scripts/enrich-definitions.py --lang <fr|en> --input data/dictionaries/<lang>-curated.txt --out <raw.tsv> [--cache-dir ...] [--offline|--refresh]` reads the existing curated v2 file, preserves WORD and TIER exactly, replaces only the definition column, and emits a raw TSV plus a stats report (enriched / lemma-fallback / kept-current / fetch-failed counts, per language).
  2. The maintainer runs the **unchanged** `scripts/prepare-curated.py --lang <lang> --input <raw.tsv> --out data/dictionaries/<lang>-curated.txt --acceptance data/dictionaries/<lang>.txt [--strict]`, which remains the sole validator (V-D1..V-D6, including the V-D4 non-containment rule) and writer.
- **Rationale**: Single responsibility; the non-containment guarantee stays enforced by the already-tested validator rather than a duplicate implementation in the new script; the enrichment script itself still pre-filters senses with the same tokenize/normalize rule so rejected senses are skipped during selection (not just detected at validation).
- **Alternatives considered**: merging enrichment into `prepare-curated.py` (rejected — mixes network fetching with validation, harder to test offline); writing the curated file directly from the enrichment script (rejected — bypasses V-D1..V-D6 validation).

## R-07: No third-party parsing dependency

- **Decision**: The script uses only the Python 3 standard library (`urllib.request`, `json`, `unicodedata`, `argparse`, `unittest`). `mwparserfromhell` is NOT used.
- **Rationale**: Constitution VII (simplicity/YAGNI); the script is maintainer-only and runs occasionally; the documented extraction subset (R-03) covers the needed cases and is fixture-tested; avoiding the dependency keeps onboarding and CI trivial.
- **Alternatives considered**: mwparserfromhell (more robust template parsing, but a new dependency for a maintainer tool; revisit only if fixture tests show the subset is insufficient).

## R-08: Version bump

- **Decision**: 1.4.0 → **1.5.0** (MINOR).
- **Rationale**: Player-visible content feature (real definitions replace placeholders) with no breaking change and no API removal; constitution VI requires MAJOR only for breaking changes. Dictionary format v2 is unchanged.

## Open items

None. All Technical Context unknowns are resolved.
