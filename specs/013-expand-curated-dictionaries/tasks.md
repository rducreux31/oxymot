# Tasks: Expand Curated Dictionaries (Both Languages)

**Input**: Design documents from `specs/013-expand-curated-dictionaries/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: Included — constitution principle III (Test-First, NON-NEGOTIABLE) applies to the
new maintainer script: tests are written first, user-approved, observed RED, then implementation.

**Organization**: Tasks are grouped by user story (US1=P1 French, US2=P1 English, US3=P2 maintainer).

**Format**: `[ID] [P?] [Story] Description with file path`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: US1/US2/US3 (user story phases only)

---

## Phase 1: Setup (Shared Infrastructure)

- [X] T001 Create `scripts/frequency-lists/` directory per plan.md project structure
- [X] T002 Create `scripts/tests/fixtures/` subdirectory for expansion fixtures (if not already present from feature 009)
- [X] T003 Bump application version `1.7.0` → `1.8.0` in `meson.build` (research R-07, MINOR)

---

## Phase 2: Foundational (Blocking Prerequisites)

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T004 [P] Prepare French frequency list `scripts/frequency-lists/fr-lexique383.txt` from Lexique383 (http://www.lexique.org, CC BY-SA 4.0): extract orthographic forms + frequency ranks, normalize (NFD, strip marks, uppercase), filter to 7–10 letters, format as `WORD<TAB>RANK` per line, sorted by rank ascending; apply the exclusion policy for proper nouns/offensive words (research R-03, R-09, contracts/frequency-lists.md)
- [X] T005 [P] Prepare English frequency list `scripts/frequency-lists/en-frequency.txt` from hermitdave/FrequencyWords (OpenSubtitles-derived, MIT): download `en_50k.txt`, normalize, filter to 7–10 letters present in `en.txt`, re-rank sequentially, format as `WORD<TAB>RANK` per line; apply the exclusion policy for proper nouns/offensive words (research R-03, R-09, contracts/frequency-lists.md)
- [X] T006 [P] Create fixture files in `scripts/tests/fixtures/`: (a) small sample acceptance dictionary (`fixture-acceptance.txt`, ~50 words of varying lengths 7–10), (b) small sample frequency list (`fixture-frequency.txt`, `WORD<TAB>RANK`), (c) small sample existing curated v2 file (`fixture-existing-curated.txt`, ~10 entries), (d) cached wikitext JSON files for fixture words under `scripts/tests/fixtures/wiktionary-cache/` (research R-05, data-model.md)
- [X] T007 Refactor `scripts/enrich-definitions.py` to expose its extraction/cleaning/filter functions as importable module-level functions (e.g., `extract_senses()`, `clean_sense()`, `sense_qualifies()`) without changing behavior — required so `expand-curated.py` can import them (research R-05); guard CLI under `if __name__ == "__main__":` if not already done

**Checkpoint**: Foundation ready — user story implementation can now begin

---

## Phase 3: User Story 1 — Larger French word selection (Priority: P1) 🎯 MVP

**Goal**: The French curated dictionary (`fr-curated.txt`) is expanded from ~120 to 600+ entries, drawn from `fr.txt`, with frequency-based tier assignment and Wiktionnaire definitions that never contain the target word.

**Independent Test**: Run the expansion pipeline for `fr` (quickstart.md steps 2–4), validate with `scripts/prepare-curated.py --strict` (zero errors, ≥600 entries, ≥150 per tier, all lengths 7–10 in every tier), then manually start French rounds at each difficulty and confirm more word variety.

### Tests for User Story 1 ⚠️ WRITE FIRST, observe RED, get user approval before implementing

- [X] T008 [P] [US1] Write RED unit tests for word selection logic: intersection of acceptance dictionary + frequency list, exclusion of existing curated words, frequency-rank sorting (data-model.md rule V-E1) in `scripts/tests/test_expand_select.py` against `scripts/tests/fixtures/`
- [X] T009 [P] [US1] Write RED unit tests for tier assignment: frequency rank thirds (top→E, middle→M, bottom→H), tier override application, existing entry tier preservation (data-model.md rules V-E2, V-E4; `TierOverride.word`, `TierOverride.tier`) in `scripts/tests/test_expand_select.py`
- [X] T010 [P] [US1] Write RED unit tests for per-cell sampling: top-N most frequent per (tier, length) cell up to `--cell-target`, warning on underfilled cells (data-model.md rule V-E3) in `scripts/tests/test_expand_select.py`
- [X] T011 [US1] Implement frequency list loading in `scripts/expand-curated.py`: parse `WORD<TAB>RANK` lines, normalize words, build word→rank map (contracts/frequency-lists.md; data-model.md `FrequencyList.word`, `FrequencyList.rank`)
- [X] T012 [US1] Implement acceptance dictionary loading in `scripts/expand-curated.py`: parse v1 format (one normalized word per line, `#` comments ignored), build word set (data-model.md `FullAcceptanceDictionary.word`)
- [X] T013 [US1] Implement existing curated v2 file loading in `scripts/expand-curated.py`: parse `WORD<TAB>TIER<TAB>definition`, preserve entries for FR-010 (data-model.md `CuratedDictionaryEntry.word`, `CuratedDictionaryEntry.tier`, `CuratedDictionaryEntry.definition`; rule V-E4)
- [X] T014 [US1] Implement candidate selection in `scripts/expand-curated.py`: intersection of acceptance + frequency lists, excluding existing curated words; sort by frequency rank ascending (make T008 GREEN; data-model.md rule V-E1)
- [X] T015 [US1] Implement tier assignment in `scripts/expand-curated.py`: frequency rank thirds within candidate pool (top→E, middle→M, bottom→H); apply tier overrides from `--tier-overrides` file if provided; preserve existing entry tiers (make T009 GREEN; data-model.md rules V-E2, V-E4)
- [X] T016 [US1] Implement per-cell sampling in `scripts/expand-curated.py`: group candidates by (tier, length), take top `--cell-target` most frequent per cell (default 50/cell → 600 new entries per language, FR-001/FR-003); always include all existing entries; warn on underfilled cells (make T010 GREEN; data-model.md rule V-E3)
- [X] T017 [US1] Implement definition fetching for new French words in `scripts/expand-curated.py`: import and call extraction functions from `enrich-definitions.py` (T007), fetch from fr.wiktionary.org via Action API with cache (same pattern as feature 009, research R-04); existing words keep current definitions; apply V-D4 non-containment pre-filter (data-model.md rule V-E5)
- [X] T018 [US1] Implement raw TSV output in `scripts/expand-curated.py`: write `WORD<TAB>TIER<TAB>definition` lines sorted by word in byte order to `--out`; stats report to stderr (existing preserved / new added / definitions enriched / lemma-fallback / kept-current / fetch-failed / per-cell counts); exit codes 0/1/2 per `contracts/expand-script.md`
- [X] T019 [US1] Implement CLI for `scripts/expand-curated.py` per `contracts/expand-script.md`: `--lang`, `--acceptance`, `--frequency`, `--existing`, `--out`, `--tier-overrides`, `--cache-dir`, `--offline`, `--refresh`, `--cell-target`; guard under `if __name__ == "__main__":`
- [X] T020 [US1] Run the French expansion pipeline: `scripts/expand-curated.py --lang fr --acceptance data/dictionaries/fr.txt --frequency scripts/frequency-lists/fr-lexique383.txt --existing data/dictionaries/fr-curated.txt --cell-target 50 --out /tmp/fr-expanded.tsv` then `scripts/prepare-curated.py --lang fr --input /tmp/fr-expanded.tsv --out data/dictionaries/fr-curated.txt --acceptance data/dictionaries/fr.txt --strict`; verify ≥600 entries, ≥150/tier, zero V-D4 errors (SC-001, SC-003, SC-004)
- [X] T021 [US1] Update `data/dictionaries/NOTICE.md`: add Lexique383 attribution (CC BY-SA 4.0) for French frequency data; update French definitions section with new retrieval date range (contracts/frequency-lists.md, research R-03)

**Checkpoint**: User Story 1 fully functional — French rounds draw from 600+ words, independently testable via quickstart.md steps 2–6 (French)

---

## Phase 4: User Story 2 — Larger English word selection (Priority: P1)

**Goal**: The English curated dictionary (`en-curated.txt`) is expanded from ~120 to 600+ entries, drawn from `en.txt`, with frequency-based tier assignment and Wiktionary definitions that never contain the target word.

**Independent Test**: Run the expansion pipeline for `en` (quickstart.md steps 2–4), validate with `scripts/prepare-curated.py --strict` (zero errors, ≥600 entries, ≥150 per tier, all lengths 7–10 in every tier), then manually start English rounds at each difficulty and confirm more word variety.

### Tests for User Story 2 ⚠️ WRITE FIRST, observe RED, get user approval before implementing

- [X] T022 [P] [US2] Write RED unit tests for English-specific definition fetching: en.wiktionary.org endpoint, `==English==` section isolation, lemma fallback for English inflected forms (e.g., `{{plural of|en|...}}`) in `scripts/tests/test_expand_pipeline.py` against `scripts/tests/fixtures/wiktionary-cache/` (research R-04)
- [X] T023 [US2] Verify/enable English language support in `scripts/expand-curated.py`: confirm `--lang en` uses en.wiktionary.org endpoint and `==English==` section patterns (already parameterized in `enrich-definitions.py` per feature 009); make T022 GREEN
- [X] T024 [US2] Run the English expansion pipeline: `scripts/expand-curated.py --lang en --acceptance data/dictionaries/en.txt --frequency scripts/frequency-lists/en-frequency.txt --existing data/dictionaries/en-curated.txt --cell-target 50 --out /tmp/en-expanded.tsv` then `scripts/prepare-curated.py --lang en --input /tmp/en-expanded.tsv --out data/dictionaries/en-curated.txt --acceptance data/dictionaries/en.txt --strict`; verify ≥600 entries, ≥150/tier, zero V-D4 errors (SC-002, SC-003, SC-004)
- [X] T025 [US2] Update `data/dictionaries/NOTICE.md`: add OpenSubtitles/FrequencyWords attribution (MIT) for English frequency data; add English Wiktionary definitions attribution (CC BY-SA 4.0, retrieval date) — replacing the current "placeholder definitions" note for English (contracts/frequency-lists.md, research R-03/R-04)

**Checkpoint**: User Stories 1 AND 2 both functional — both languages draw from 600+ words

---

## Phase 5: User Story 3 — Reproducible regeneration as maintainer (Priority: P2)

**Goal**: The expansion pipeline is fully documented and reproducible from a clean checkout; `--offline` mode works from cache; all automated checks pass.

**Independent Test**: From a clean checkout, follow quickstart.md steps 1–5 exactly; confirm the pipeline runs end-to-end, `prepare-curated.py --strict` passes, and all automated tests pass.

### Tests for User Story 3 ⚠️ WRITE FIRST, observe RED, get user approval before implementing

- [X] T026 [P] [US3] Write RED end-to-end pipeline test in `scripts/tests/test_expand_pipeline.py`: fixture acceptance + frequency + existing curated + cached wikitext → `expand-curated.py` → raw TSV → `prepare-curated.py` validation → assert output format v2 compliance, tier distribution, V-D4 compliance (data-model.md rules V-E1 through V-E5)
- [X] T027 [P] [US3] Write RED test for `--offline` mode: run `expand-curated.py --offline` with warm cache → same output as online run; cache miss → word keeps existing definition or is skipped with warning (research R-05)
- [X] T028 [US3] Implement `--offline` and `--refresh` modes in `scripts/expand-curated.py`: `--offline` reads cache only (cache miss = fetch failure, word keeps existing definition); `--refresh` ignores cache and refetches (make T027 GREEN; research R-05)
- [X] T029 [US3] Make T026 GREEN: fix any issues found by the end-to-end pipeline test
- [X] T030 [US3] Verify reproducibility: run the full pipeline twice from clean state with the same cache; confirm byte-identical output (FR-007, SC-006; research R-05)
- [X] T031 [US3] Review and finalize `quickstart.md`: ensure all steps are accurate, commands work as written, troubleshooting table is complete
- [X] T038 [US3] Document the word-selection policy for proper nouns, abbreviations, and offensive words (spec.md Edge Cases; research R-09) in `scripts/README.md` and `quickstart.md`

**Checkpoint**: All user stories functional — pipeline is reproducible and documented

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T032 [P] Run full Vala regression test suite: `meson test -C build` — confirm zero failures (runtime unchanged)
- [X] T033 [P] Run full Python test suite: `cd scripts && python3 -m unittest discover -s tests -v` — confirm all tests pass (existing + new)
- [X] T034 [P] Run automated GUI test suite (tests/gui/) as regression — confirm no IHM regressions
- [X] T035 Update `scripts/README.md` with documentation for `expand-curated.py` (usage, arguments, pipeline overview)
- [X] T036 Final review of `data/dictionaries/NOTICE.md` for completeness and license compliance (all sources attributed: Dicollecte MPL 2.0, dwyl Unlicense, Wiktionnaire CC BY-SA 4.0, Wiktionary CC BY-SA 4.0, Lexique383 CC BY-SA 4.0, FrequencyWords MIT)
- [X] T037 Run quickstart.md validation end-to-end as final acceptance check

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion — BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational — French expansion (MVP)
- **User Story 2 (Phase 4)**: Depends on Foundational + US1 script existing — English expansion (shares the same script)
- **User Story 3 (Phase 5)**: Depends on US1 + US2 — reproducibility and documentation
- **Polish (Phase 6)**: Depends on all user stories complete

### User Story Dependencies

- **US1 (P1, French)**: Can start after Foundational — No dependencies on other stories
- **US2 (P1, English)**: Can start after Foundational — Shares `expand-curated.py` with US1; the script is language-parameterized so US2 mostly involves running the pipeline for `en` and verifying English-specific patterns
- **US3 (P2, Maintainer)**: Can start after US1 + US2 — Adds offline mode, reproducibility verification, and documentation

### Within Each User Story

- Tests MUST be written and FAIL (RED) before implementation, per constitution principle III
- Models/loading before selection logic
- Selection logic before definition fetching
- Core implementation before pipeline run
- Story complete before moving to next priority

### Parallel Opportunities

- T004, T005, T006 (frequency lists + fixtures) can run in parallel
- T008, T009, T010 (US1 tests) can run in parallel
- T011, T012, T013 (US1 loading functions) can run in parallel
- T022 (US2 test) can run in parallel with US1 implementation
- T026, T027 (US3 tests) can run in parallel
- T032, T033, T034 (regression suites) can run in parallel

---

## Parallel Example: User Story 1

```bash
# Launch all US1 tests together (WRITE FIRST, observe RED):
Task: "T008 [P] [US1] Write RED unit tests for word selection logic in scripts/tests/test_expand_select.py"
Task: "T009 [P] [US1] Write RED unit tests for tier assignment in scripts/tests/test_expand_select.py"
Task: "T010 [P] [US1] Write RED unit tests for per-cell sampling in scripts/tests/test_expand_select.py"

# Launch all US1 loading functions together:
Task: "T011 [US1] Implement frequency list loading in scripts/expand-curated.py"
Task: "T012 [US1] Implement acceptance dictionary loading in scripts/expand-curated.py"
Task: "T013 [US1] Implement existing curated v2 file loading in scripts/expand-curated.py"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001–T003)
2. Complete Phase 2: Foundational (T004–T007) — CRITICAL, blocks all stories
3. Complete Phase 3: User Story 1 (T008–T021) — French expansion
4. **STOP and VALIDATE**: Run quickstart.md steps 2–6 for French; confirm 600+ entries, tier balance, definition compliance
5. Deploy/demo if ready (French-only MVP)

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add US1 (French) → Test independently → Deploy/Demo (MVP!)
3. Add US2 (English) → Test independently → Deploy/Demo
4. Add US3 (Maintainer reproducibility) → Test independently → Deploy/Demo
5. Polish → Final validation

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: US1 (French expansion — the bulk of the script)
   - Developer B: US2 prep (English fixtures, frequency list verification)
3. US2 mostly involves running the shared script for English + verification
4. US3 follows after both languages are working

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail (RED) before implementing (constitution principle III)
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- The script `expand-curated.py` is shared between US1 and US2 — US1 builds the core, US2 verifies/enables the English language path
- No Vala source changes are expected; all work is in Python maintainer tooling + data files
