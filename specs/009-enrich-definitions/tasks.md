# Tasks: Enriched Dictionary Definitions (French-first scope)

**Input**: Design documents from `specs/009-enrich-definitions/`

**Scope revision (2026-12-30, user decision)**: delivery is **French-only for now**
(Wiktionnaire → `fr-curated.txt`). All English tasks are **DEFERRED** (see bottom section);
the script is written language-generic so the English phase is a later increment.
Goal tracking: `goal-112bd9cac8bb2ad3`, token budget 500k.

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: Included — constitution principle III (Test-First, NON-NEGOTIABLE) applies to the
new maintainer script: tests are written first, user-approved, observed RED, then implementation.

**Organization**: Tasks are grouped by user story (US1=P1, US2=P2, US3=P3).

**Format**: `[ID] [P?] [Story] Description with file path`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: US1/US2/US3 (user story phases only)

---

## Phase 1: Setup (Shared Infrastructure)

- [x] T001 Create `scripts/tests/` and `scripts/tests/fixtures/` directories per plan.md project structure
- [x] T002 Add `scripts/.wiktionary-cache/` to `.gitignore` (maintainer-local fetch cache, research R-05)
- [x] T003 Bump application version `1.4.0` → `1.5.0` in `meson.build` (research R-08, MINOR)

---

## Phase 2: Foundational (Blocking Prerequisites)

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [x] T004 [P] Create French fixture wikitext pages in `scripts/tests/fixtures/`: (a) fr lemma page (`== {{langue|fr}} ==` + `=== {{S|nom|fr}} ===` + several `#` senses with templates/links/refs), (b) fr inflected-form page (e.g., `{{fr-form of|...}}` / conjugation-of line), (c) a page whose senses all contain the target word as a whole token, (d) a page whose senses are empty after cleaning (templates/refs only) — per research R-03/R-04. English fixtures DEFERRED.
- [x] T005 Implement `normalize()` and `tokenize()` helpers in `scripts/enrich-definitions.py`, mirroring `scripts/prepare-curated.py` and `src/dict/normalize.vala` exactly (NFD, strip combining marks, uppercase; A–Z token split) — required by every filter task (data-model.md rule E-02 / V-D4)

**Checkpoint**: Foundation ready — user story implementation can now begin

---

## Phase 3: User Story 1 — Voir une vraie définition pendant une partie (Priority: P1) 🎯 MVP

**Goal**: The enrichment pipeline exists and the **French** curated dictionary carries real,
word-specific Wiktionnaire definitions that never contain the target word; players see them
during rounds.

**Independent Test**: Run the pipeline for `fr` (quickstart.md scenario 3, French variant),
validate with `scripts/prepare-curated.py` (zero V-D4 errors, ≥90% word-specific definitions
per the stats report), then manually start a French round and confirm the displayed definition
is word-specific and does not contain the target word.

### Tests for User Story 1 ⚠️ WRITE FIRST, observe RED, get user approval before implementing

- [x] T006 [P] [US1] Write RED unit tests for wikitext subset extraction and cleaning (fr language section `== {{langue|fr}} ==` isolation, POS sections `=== {{S|...|fr}} ===`, `#`/`##` sense lines, template stripping with nested braces, `[[a|b]]`→`b` link conversion, ref/comment removal, empty-after-cleaning drop) in `scripts/tests/test_enrich_extract.py` against `scripts/tests/fixtures/` (research R-03)
- [x] T007 [P] [US1] Write RED unit tests for candidate filtering and fallback: sense rejected when a normalized token equals the target word (data-model.md `CandidateSense.qualifies`, rule E-02); first qualifying sense selected in document order; current definition kept when no sense qualifies (data-model.md `EnrichmentInput.current_definition`, rule E-03) in `scripts/tests/test_enrich_filter.py`

### Implementation for User Story 1

- [x] T008 [US1] Implement wikitext subset extraction + cleaning in `scripts/enrich-definitions.py` per research R-03, **French patterns** (`== {{langue|fr}} ==`, `=== {{S|...|fr}} ===`) while keeping the section logic language-parameterized (make T006 GREEN)
- [x] T009 [US1] Implement sense selection with the V-D4 non-containment filter and current-definition fallback in `scripts/enrich-definitions.py` (make T007 GREEN; cites data-model.md `CandidateSense.qualifies` and `EnrichmentInput.current_definition`)
- [x] T010 [US1] Implement curated v2 input reading (comment lines `#` ignored) preserving `word` and `tier` exactly (data-model.md `EnrichmentInput.word` / `EnrichmentInput.tier`, rule E-01) and raw TSV output (`WORD<TAB>TIER<TAB>definition`, input order, no header) in `scripts/enrich-definitions.py`
- [x] T011 [US1] Implement Action API fetch in `scripts/enrich-definitions.py` per research R-01/R-05: `action=parse&page=<word>&prop=wikitext&format=json&formatversion=2` on **fr.wiktionary.org**, sequential requests, descriptive `User-Agent` with contact, `maxlag`, `Retry-After` honored on 429; cache read/write as JSON records with `word`, `lang`, `wikitext`, `fetched_at`, `revision_id` (data-model.md `CachedPage.*`) under `scripts/.wiktionary-cache/fr/` — endpoint language-parameterized for the deferred English phase
- [x] T012 [US1] Implement lemma fallback for inflection-of entries in `scripts/enrich-definitions.py` per research R-04: detect French inflection-of templates/lines (e.g., `{{fr-form of|...}}`, « pluriel de », conjugation lines), extract lemma, fetch lemma page (same cache), add lemma senses as candidates; filter still applies against the inflected target word
- [x] T013 [US1] Implement CLI (`--lang`, `--input`, `--out`, `--cache-dir`), all-or-nothing TSV write (rule E-04), stats report to stderr, and exit codes 0/1/2 in `scripts/enrich-definitions.py` per `contracts/enrich-script.md` (data-model.md `EnrichmentReport.*` counts); guard CLI under `if __name__ == "__main__":` so tests can import the module
- [x] T014 [US1] Run the pipeline for French: `scripts/enrich-definitions.py --lang fr --input data/dictionaries/fr-curated.txt --out /tmp/fr-enriched.tsv` then `scripts/prepare-curated.py --lang fr --input /tmp/fr-enriched.tsv --out data/dictionaries/fr-curated.txt --acceptance data/dictionaries/fr.txt --strict`; verify zero V-D4 errors and ≥90% word-specific definitions (SC-002) in the stats report
- [x] T015 [US1] Add the French definitions attribution section to `data/dictionaries/NOTICE.md` per `contracts/attribution.md` (source Wiktionnaire, retrieval date matching the cache `fetched_at`, CC BY-SA 4.0 link, share-alike note for derived files)

**Checkpoint**: User Story 1 fully functional — French rounds show real definitions,
independently testable via quickstart.md scenarios 3 and 6 (French variant)

---

## Phase 4: User Story 2 — Jouer hors-ligne avec les définitions enrichies (Priority: P2)

**Goal**: `--offline` mode guarantees network-free regeneration from cache, and French play
is fully offline with bundled definitions.

**Independent Test**: Disconnect from the network; regenerate the French curated file from
cache only (`--offline`); build, install, play French rounds with no connectivity and confirm
word-specific definitions are displayed (quickstart.md scenarios 2, 3, 4, 6 — French variant).

### Tests for User Story 2 ⚠️ WRITE FIRST, observe RED, get user approval before implementing

- [x] T016 [P] [US2] Write RED unit tests for cache behavior in `scripts/tests/test_enrich_cache.py`: cache hit avoids network; `--offline` cache miss counts as fetch failure and keeps the current definition (rules E-03/E-04); `--refresh` ignores cache; `--offline` and `--refresh` are mutually exclusive (exit code 1)

### Implementation for User Story 2

- [x] T017 [US2] Implement `--offline` / `--refresh` modes and cache-miss-as-fetch-failure handling in `scripts/enrich-definitions.py` (make T016 GREEN; research R-05)
- [x] T018 [US2] Verify offline regeneration end-to-end: with networking disabled, re-run French with `--offline` against the populated `scripts/.wiktionary-cache/` and confirm byte-identical TSV output vs the online run (rule E-05, quickstart.md scenario 2, French variant)

**Checkpoint**: User Stories 1 AND 2 both work independently — French enriched,
offline play and offline regeneration verified

---

## Phase 5: User Story 3 — Régénérer les dictionnaires enrichis en tant que mainteneur (Priority: P3)

**Goal**: A documented, reproducible regeneration procedure with failure safety, so a
maintainer can re-run enrichment from a clean checkout without manual per-word editing.

**Independent Test**: Follow the documented procedure on a clean checkout (quickstart.md
scenarios 2–4, French variant): fixture-cache pipeline test passes, simulated source
unavailability leaves `data/dictionaries/` untouched (`git status --porcelain` clean), and
repeated runs with the same cache produce byte-identical output (SC-004, rules E-04/E-05).

### Tests for User Story 3 ⚠️ WRITE FIRST, observe RED, get user approval before implementing

- [x] T019 [P] [US3] Write RED end-to-end pipeline test in `scripts/tests/test_enrich_pipeline.py`: fixture cache → `enrich-definitions.py --offline` → raw TSV → `scripts/prepare-curated.py` validation passes; assert WORD/TIER preservation (rule E-01, data-model.md `EnrichmentInput.word`/`tier`) and that no emitted definition contains its target word (rule E-02)
- [x] T020 [P] [US3] Write RED failure-safety test in `scripts/tests/test_enrich_pipeline.py`: empty cache + `--offline` → exit 0 with fetch-failure counts in the report, current definitions kept (rule E-03), and no partial TSV written on error (rule E-04)

### Implementation for User Story 3

- [x] T021 [US3] Make T019/T020 GREEN; fix any pipeline issues they reveal in `scripts/enrich-definitions.py`
- [x] T022 [US3] Write the maintainer regeneration procedure in `scripts/README.md` (new file): prerequisites, the two-step commands for French, cache management (`--offline`/`--refresh`), attribution update step, and failure behavior — per `contracts/enrich-script.md` and quickstart.md scenarios 2–4 (FR-005, SC-004)

**Checkpoint**: All user stories independently functional — the procedure is documented
and proven reproducible and failure-safe

---

## Phase 6: Polish & Cross-Cutting Concerns

- [x] T023 [P] Run the full quickstart.md validation (French variant): unit suites (`python3 -m unittest discover -s scripts/tests -v`), offline pipeline, failure safety (scenarios 1–4)
- [x] T024 [P] Run the Vala regression suite: `meson setup build && meson test -C build` — all existing tests must pass unchanged (quickstart.md scenario 5)
- [ ] T025 Perform the manual IHM validation scenarios (quickstart.md scenario 6, French variant): word-specific definitions displayed during French rounds in all difficulties, no definition contains the target word, offline play works, round-end display unchanged (win/loss shows definition + word; abandon shows neither); record results in this file's completion notes (constitution principle III temporary IHM exception)
- [x] T026 Review the enriched `data/dictionaries/fr-curated.txt` diff for definition quality (odd senses, leftover markup, wrong-language senses); manually fix outliers via the input file and re-run the pipeline
- [x] T027 Final review: `contracts/attribution.md` requirements fully satisfied in `data/dictionaries/NOTICE.md` (French section); version `1.5.0` in `meson.build`; no runtime (`src/`) changes introduced

---

## DEFERRED — English phase (next increment, out of the 500k budget)

- English fixtures (en lemma / inflection-of pages) in `scripts/tests/fixtures/`
- en.wiktionary.org endpoint activation + `==English==` section patterns (script is already language-parameterized per T008/T011)
- English extraction tests, pipeline run for `en`, regeneration of `data/dictionaries/en-curated.txt`
- English attribution section in `data/dictionaries/NOTICE.md`
- English variants of quickstart.md scenarios and manual IHM validation

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories
- **User Stories (Phase 3–5)**: All depend on Foundational completion; US1 → US2 → US3 sequential
  (US2/US3 extend the same script file)
- **Polish (Phase 6)**: Depends on all user stories complete

### Parallel Opportunities

- T004 (fixtures) and T005 (normalize/tokenize) are independent [P]
- T006 and T007 (US1 test files) are independent [P]
- T019 and T020 (US3 test files) are independent [P]
- T023 and T024 (final validation suites) are independent [P]

### Within Each User Story

- Tests MUST be written, observed RED, and user-approved before implementation (constitution III)
- Helpers before filters; filters before fetch; fetch before CLI; CLI before data regeneration
- Story complete (checkpoint) before moving to the next priority

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001–T003)
2. Complete Phase 2: Foundational (T004–T005)
3. Complete Phase 3: User Story 1 (T006–T015) — tests RED → approved → GREEN, pipeline,
   French data regenerated, NOTICE.md updated
4. **STOP and VALIDATE**: quickstart.md scenario 3 (French run) and scenario 6 (manual IHM,
   French rounds)
5. Deploy/demo if ready — French players see real definitions (MVP!)

### Incremental Delivery

1. Setup + Foundational → foundation ready
2. Add US1 → test independently → demo (MVP: French enriched)
3. Add US2 → test independently → demo (offline guarantees)
4. Add US3 → test independently → demo (documented, reproducible maintainer procedure)
5. Polish phase → full validation, then release 1.5.0
6. Later increment (out of current budget): English phase per DEFERRED section

---

## Notes

- [P] tasks = different files, no dependencies on incomplete tasks
- [US1]/[US2]/[US3] labels map tasks to spec.md user stories for traceability
- Implementation tasks T008–T013, T017, T021 all touch `scripts/enrich-definitions.py`
  and MUST be executed sequentially within their story
- Tests load the script via `importlib` (filename contains a hyphen); keep the script
  importable without side effects (CLI guarded under `if __name__ == "__main__"`)
- Verify tests FAIL (RED) before implementing, and get user approval of the tests per
  constitution principle III
- Commit after each task or logical group; stop at any checkpoint to validate the story
- data-model.md citations: `EnrichmentInput.word`/`tier`/`current_definition` (E-01/E-03),
  `CandidateSense.qualifies` (E-02), `CachedPage.*` (R-05), `EnrichmentReport.*` (stats)
- Token budget: 500k (goal `goal-112bd9cac8bb2ad3`); English phase explicitly out of scope

## Completion notes (2026-12-30)

- **T001–T024, T026–T027 done; T025 (manual IHM) left for the user** — requires
  running the app on a GNOME desktop; all automated evidence is green.
- **Substring rule discovery**: the runtime integration test
  (`test_difficulty_flow.vala`, FR-007) asserts `!normalized_def.contains(target)`
  — stricter than the whole-word V-D4 validator rule. The enrichment pre-filter
  (E-02) was narrowed accordingly (data-model.md); verified 0 substring
  violations across all 122 entries + 20/20 meson tests (4 runs, random draws).
- **Real-world wikitext patterns** added to fixtures/tests: `#sense` without
  space, anchor links `[[a#x|b]]`, `du verbe X` conjugation lines, senses
  wrapped over two lines, pages without a French section (search fallback).
- **Quality review (T026)**: 13 entries flagged; outcomes:
  - ABRICOT: fixed via new maintainer override mechanism
    (`--overrides scripts/definition-overrides-fr.tsv`, project-owned
    definition) — the fruit sense contains ABRICOT as substring (abricotier)
    and the next sense was the misleading slang "Vulve.".
  - BABELAT/BABELLE "Bavarder.": verified CORRECT (forms of verb "babeler").
  - AALENIEN: legitimate fallback (no French Wiktionnaire entry).
  - Near-misses (AALENIENNE/S, ABATTEUR/S/EUSE, BACHENT, BELFORTAIN, PERDANT,
    GAGNANT): reviewed and ACCEPTED — inherent to lemma-based definitions,
    pass all automated rules incl. the runtime substring test; flagged as
    validator warnings for future maintainer tuning.
- **Final stats**: 122 entries, 121 word-specific (99.2% ≥ SC-002 90%),
  0 fetch failures, 40/40 Python tests, 20/20 meson tests, offline
  regeneration byte-identical (E-05).
