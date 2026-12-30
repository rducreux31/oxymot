# Tasks: Difficulty Modes & Curated Dictionary

**Input**: Design documents in `specs/008-difficulty-modes/` (plan.md, spec.md, research.md, data-model.md, contracts/dictionary-format.md, contracts/settings.md, contracts/ui.md, quickstart.md)

**Prerequisites**: constitution 2.1.0; all design documents complete; features 001–007 implemented.

**Tests**: Included because constitution principle III mandates test-first for game logic, library contracts, and settings (tests written → user approved → tests fail → then implement). No automated IHM test tasks are added under the temporary 2026-12-29 exception; IHM rendering/navigations is covered by the manual scenarios in quickstart.md (T021).

**Organization**: Phase 1 = RED tests with an approval gate (constitution III). Phase 2 = foundational library/settings/data infrastructure. Phase 3 = user stories US1 (P1, difficulty selection) + US3 (P2, definition display during the round — moved into the MVP at user request 2026-12-30). Phase 4 = US2 (P2, curated dictionary content). Phase 5 = docs/version. Phase 6 = validation. Task numbering restarts at T001 for this feature (convention of features 006/007).

**Format**: `[ID] [P?] [Story] Description` — **[P]**: parallelizable (different files, no dependencies); **[Story]**: user story label (US1/US2/US3 from spec.md).

## Phase 1: RED automated tests (no automated IHM tests)

**Purpose**: Prove the new behavior fails before implementation (constitution III).

- [ ] T001 [P] Add unit tests in `tests/unit/dict/test_difficulty.vala` and register the suite in `tests/unit/dict/meson.build`; cover `data-model.md` `DifficultyLevel`: `gsettings_string` mapping `"easy"/"medium"/"hard"` ↔ `EASY/MEDIUM/HARD` in both directions, `file_code` mapping `E/M/H`, and rejection (error, never silent fallback) of unknown strings and codes.
- [ ] T002 [P] Add unit tests in `tests/unit/dict/test_curated_dictionary.vala` and register the suite in `tests/unit/dict/meson.build`; cover `data-model.md` `CuratedDictionary` and `DictionaryEntry` against small fixture v2 files: header `# oxymot-dictionary-format: 2` accepted, any other version → `BAD_FORMAT`; comment lines ignored; entries parsed as exactly three tab-separated fields per `contracts/dictionary-format.md`; malformed lines counted (not silently accepted); `by_length_tier` grouping per `DictionaryEntry.length` and `DictionaryEntry.tier`; `pick_target(length, tier)` returns a word from the matching cell and throws `NO_WORDS_FOR_LENGTH_TIER` on an empty cell; `definition_of(word)` returns `DictionaryEntry.definition` and throws for non-curated words; `contains(word)` reflects curated membership; `DictionaryEntry.word` normalization rules (A–Z, 7–10 letters) enforced on load.
- [ ] T003 [P] Amend `tests/unit/core/test_settings.vala` per `contracts/settings.md`: default difficulty is `"medium"` on a fresh profile; set/get round-trip for each of the three levels via `Oxymot.Core.Settings`; an invalid stored value is rejected.
- [ ] T004 [P] Amend the round unit tests in `tests/unit/core/` (extend the existing round suite) per `data-model.md` `Round`: the constructor accepts a difficulty and the drawn target always matches (language, `RoundSettings.word_length`, `RoundSettings.difficulty`) — SC-004; the deterministic `with_target` constructor rejects a target that is not a curated entry for the (language, length, difficulty) cell; guess membership is still validated against the v1 acceptance `Dictionary` (FR-008, user-confirmed), not the curated set.
- [ ] T005 [P] Add integration tests in `tests/integration/test_difficulty_flow.vala` and register the suite in `tests/integration/meson.build`; play full rounds through the public `Round` API for each difficulty with the real bundled data: targets match the selected tier; a legitimate guess absent from the curated set but present in the v1 list is accepted (FR-008); a non-word is rejected without consuming an attempt; difficulty cannot be changed mid-round and applies to the next round; the curated definition is retrievable during the round (game-page display, FR-012) and at round end on win and loss, while the abandon dialog exposes neither word nor definition (R-08).

**Approval gate (constitution III)**: the user must review and explicitly approve the tests written in T001–T005 before the RED check below is recorded and before any implementation task (T006 onward) begins.

**Independent RED check**: reconfigure/compile and record the expected failure caused by the missing `DifficultyLevel`, `CuratedDictionary`, settings `difficulty`, and `Round` difficulty APIs before writing implementation code.

## Phase 2: Foundational (blocking prerequisites)

**Purpose**: Core infrastructure that MUST be complete before any user story implementation.

- [ ] T006 Add the `difficulty` key (type `s`, choices `easy`/`medium`/`hard`, default `"medium"`) to `data/org.oxymot.gschema.xml` exactly per `contracts/settings.md`; verify with `glib-compile-schemas --strict --dry-run data`.
- [ ] T007 [P] Implement the `DifficultyLevel` enum in `src/dict/difficulty.vala` per `data-model.md` `DifficultyLevel` (values `EASY/MEDIUM/HARD`, `gsettings_string` and `file_code` mappings, unknown-value errors) and register the file in `src/dict/meson.build`.
- [ ] T008 Implement `CuratedDictionary` in `src/dict/curated-dictionary.vala` (new file; register in `src/dict/meson.build`) per `data-model.md` `CuratedDictionary` and `DictionaryEntry` (including `DictionaryEntry.language`, set from the loaded file's language) and `contracts/dictionary-format.md` format v2: GResource loading from `/org/oxymot/dictionaries/<lang>-curated.txt`, header/version check (`BAD_FORMAT` on unknown version), three-field tab parsing with malformed-line counting, `entries` / `by_length_tier` / `pick_target(length, tier)` (throwing `NO_WORDS_FOR_LENGTH_TIER`) / `definition_of(word)` / `contains(word)` / `format_version` / entry counts. Keep the library GTK-free and free of core imports (existing layering note in `src/dict/dictionary.vala`); no word or definition content in any log (FR-013).
- [ ] T009 Extend `Oxymot.Core.Settings` in `src/core/settings.vala` with difficulty get/set backed by the new GSettings key, per `data-model.md` `RoundSettings.difficulty` and `contracts/settings.md` (default `"medium"`, invalid value rejected); keep the class GTK-free.
- [ ] T010 Create `scripts/prepare-curated.py` implementing validation rules V-D1…V-D6 of `data-model.md` for format v2 files: header/three-field/tier-code checks (V-D1), word normalization A–Z 7–10 + dedupe (V-D2, `DictionaryEntry.word`), non-empty definition (V-D3, `DictionaryEntry.definition`), whole-word non-containment of the normalized word in the normalized definition with inflected-form warnings (V-D4, FR-007 / research R-02), coverage floor ≥50 entries per (language, tier, length) cell reported as an error with `--strict` and as a warning otherwise (V-D5, SC-003), and cross-check that every curated word exists in the v1 acceptance file (V-D6). Reuse the normalization approach of `scripts/prepare-dictionaries`.
- [ ] T011 [P] Create seed curated data files `data/dictionaries/fr-curated.txt` and `data/dictionaries/en-curated.txt` (format v2 per `contracts/dictionary-format.md`, small valid seed content clearly marked as seed in the header comments, every word present in the corresponding v1 file) and wire them into `data/oxymot.gresource.xml` and `data/meson.build` so the T005 suite can run against real bundled resources. The seed is replaced by the full corpus in T017.
- [X] T022 Regenerate the French acceptance list `data/dictionaries/fr.txt` from the **MPL 2.0 Dicollecte « Classique » v7.7 mirror** per research R-12 / FR-015 / `contracts/dictionary-format.md` §v1 (user-confirmed 2026-12-30). **Completed 2026-12-30** (executed ahead of the feature implementation at user request): fetched `fr.dic`/`fr.aff` from the LibreOffice/dictionaries mirror; `unmunch` proved incompatible (`FLAG long`), so expansion used a superset generator (rules without conditions, depth ≤ 3) filtered through the reference Hunspell 1.7.2 engine (`hunspell -G`, obtained via `apt-get download` + local extraction — no root); 2 850 218 engine-accepted forms → 200 456 normalized words (vs 202 807 before). `data/dictionaries/NOTICE.md` rewritten (MPL 2.0 attribution, GPL-3.0 deviation warning and LouanBen/wordle-fr reference removed). Nine test words that left the dictionary were replaced with engine-verified equivalents preserving green-position semantics (ABACOST→ABATTIS/ABATTIT, ABACOSTS→ABATTOIR, BEDEASTE→BENEVOLE, BELARUSSE→BELASSIEZ, BELARUSSES→BELFORTAIN, BABOLAT→BABELAT, BABALLE→BABELLE, BABICHE→BABIOLE) in `tests/unit/core/test_discovery.vala`, `test_help.vala`, `test_timeout.vala`; full suite 16/16 green after rebuild. (ID assigned at addition on 2026-12-30; logically part of Phase 2.)

**Checkpoint**: Foundation ready — the app can load curated entries, settings expose difficulty, and the validation script exists; user story implementation can begin.

## Phase 3: User Stories 1 & 3 — difficulty selection + definition display (P1/P2) 🎯 MVP

**Story goal**: the player chooses Easy / Medium / Hard on the starting page; the target word is drawn from the matching frequency tier of the active language; the choice persists, defaults to Medium, and is locked mid-round (FR-001…FR-004, FR-011). During the round, the player sees the target word's definition on the game page — the clue from which they deduce the word (FR-012, user-confirmed 2026-12-30) — and at round end on win/loss; the abandon dialog reveals nothing (R-08).

**Independent test criteria**: T001–T005 pass (with seed data); manual IHM scenarios 1–10 of `quickstart.md` (tracked in T021).

- [ ] T012 [US1] Integrate difficulty into the round in `src/core/round.vala` per `data-model.md` `Round`: constructor gains a `DifficultyLevel` parameter and draws the target via `CuratedDictionary.pick_target(word_length, difficulty)`; `with_target` additionally validates the deterministic target against the curated (language, length, difficulty) cell; guess membership checks stay on the v1 acceptance `Dictionary` (FR-008). Update all construction sites (`src/ui/main.vala`, `src/ui/game-page.vala`) to load both the v1 acceptance `Dictionary` and the `CuratedDictionary` once at startup and to pass `Settings.difficulty` when constructing a `Round`.
- [ ] T013 [US1] Add the difficulty selector to `src/ui/starting-page.vala` per `contracts/ui.md`: an Easy / Medium / Hard control next to the existing language and word-length controls, bound to `Settings.difficulty`, localized labels in the active language, keyboard-accessible and screen-reader labelled; the mid-round lock remains structural (starting page reachable only between rounds, FR-004) — add no extra guard code unless verification finds a gap (constitution VII).
- [ ] T014 [US1] Extend logging in `src/core/logging.vala` per research R-09: `log_round_start` gains a `difficulty` field (level name only); `log_dictionary_loaded` reports acceptance-word and curated-entry counts separately. No target word, definition, letters, positions, or guesses in any event (FR-013).

- [ ] T018 [US3] Implement the definition display per `contracts/ui.md`: (a) on the game page (`src/ui/game-page.vala`), show `CuratedDictionary.definition_of(target)` throughout the round, from round start, in the active language with original script preserved — the clue from which the player deduces the word (FR-012, user-confirmed 2026-12-30); (b) in `src/ui/end-round-dialog.vala`, on win and loss show the definition below the target word; on abandon show neither word nor definition. Expose the definition through the core from round start (e.g. a `Round` accessor for the target's definition, or the lookup result passed from the UI); no definition text in logs (FR-013). *(Moved from Phase 5 into the MVP at user request 2026-12-30.)*

**Checkpoint**: User Stories 1 and 3 are functional with the seed data — difficulty is selectable, persisted, locked mid-round, constrains target draws, and the target word's definition is displayed during the round.

## Phase 4: User Story 2 — curated dictionary with definitions (P2)

**Story goal**: the project owns its dictionary: every target word carries a definition that does not contain the word, classified into a difficulty tier, in both languages, meeting the coverage floor (FR-005…FR-010, SC-002, SC-003).

**Independent test criteria**: `scripts/prepare-curated.py --strict` exits 0 on both language files (V-D1…V-D6, including ≥50 entries per cell); T002/T005 pass against the full corpus.

- [ ] T015 [US2] Bootstrap the corpus per research R-03/R-11: obtain the frequency-ranked lists (fr: Lexique383, CC BY-SA 4.0; en: open frequency list — record exact source and license), extract 7–10-letter candidates present in the v1 acceptance files, assign tiers by rank thresholds, and support a maintainer override file per language mapping individual words to a different tier (promoting sustained/rare words into Hard). Record all sources, licenses, and attribution in `data/dictionaries/NOTICE.md`.
- [ ] T016 [US2] Attach definitions per research R-04: extract candidate definitions from Wiktionary (fr/en editions, CC BY-SA 4.0), keep the original script, run the V-D4 whole-word non-containment check, and maintainer-review every rejection and inflection warning (rewrite offending definitions so the defined word never appears in its own definition, FR-007). Update `data/dictionaries/NOTICE.md` with the Wiktionary attribution ("Based on Wiktionary content as of <date>, CC BY-SA 4.0") and the share-alike note for the derived files.
- [ ] T017 [US2] Generate the final `data/dictionaries/fr-curated.txt` and `data/dictionaries/en-curated.txt` with `scripts/prepare-curated.py --strict` and iterate until both files pass V-D1…V-D6 including the ≥50-entries-per-cell floor (SC-002, SC-003) — this replaces the T011 seed content; commit the data files, override files, and NOTICE.md together.

**Checkpoint**: User Stories 1 AND 2 both work — the full curated corpus is bundled and validated, and difficulty tiers draw from real frequency-classified words with definitions.

## Phase 5: Documentation and version

- [ ] T019 Bump the application version 1.3.0 → 1.4.0 (MINOR, additive per constitution VI and research R-10) in `meson.build`, `packaging/snap/snapcraft.yaml`, and `README.md`; update the README feature list (difficulty modes, curated dictionary with definitions, definition display at round end) and reference `specs/008-difficulty-modes/` alongside the existing feature directories.

## Phase 6: Validation and final review

- [ ] T020 Reconfigure, compile, and run all headless tests with `meson test -C builddir --print-errorlogs` (new suites T001–T005 plus all pre-existing suites as regression); run `glib-compile-schemas --strict --dry-run data` and `scripts/prepare-curated.py --strict` on both curated files; record results and explicitly note any validation not performed.
- [ ] T021 Perform the manual IHM validation scenarios in `specs/008-difficulty-modes/quickstart.md` §3 (difficulty selection and persistence; Medium default on fresh profile; mid-round lock; tier spot-check; definition visible during the round; definition on win; definition on loss; nothing revealed on abandon; guess acceptance against the v1 list; log content check) when a graphical display is available, and record results only with evidence. This task satisfies the constitution principle III manual-validation MUST; do not mark it complete until actually performed or explicitly deferred by user decision.

## Dependencies and execution order

```text
T001 + T002 + T003 + T004 + T005 (RED, parallel) → approval gate →
T006 → T007/T008/T009/T010/T011 (foundational; T007 ∥ T011, others sequential per file) →
T012 → T013 → T014 → T018 (US1+US3, MVP) → T015 → T016 → T017 (US2) →
T019 (docs/version, independent files — may run in parallel after T014) → T020 → T021
```

T001–T005 may be written in parallel (different files). T008 supplies the `CuratedDictionary` API required by T002/T004/T005 vectors, so implementation follows the RED check. T012 requires T007–T011 (enum, loader, settings, script, seed data). T013 requires T012 (round construction wiring) and T009. T015–T017 are data work depending on T010 (validation script) and replace the T011 seed. T018 requires T012 (round/dictionary wiring) and T011 (seed definitions); it was moved into the MVP (Phase 3) at user request 2026-12-30, and T017 later replaces the seed definitions with the full corpus. T020 requires T012–T018 and T022 complete (the full regression runs against the regenerated MPL 2.0 French list). T022 is independent data work (completed 2026-12-30, ahead of the feature implementation): it has no dependency on the other tasks but MUST remain complete before T020 and before any public release (FR-015). T021 remains open until manual IHM validation is actually performed or explicitly deferred by user decision. No task adds a CLI or automated IHM test.

## Parallel examples

```text
# RED tests (independent files):
Task: "T001 [P] unit tests in tests/unit/dict/test_difficulty.vala + meson.build"
Task: "T002 [P] unit tests in tests/unit/dict/test_curated_dictionary.vala + meson.build"
Task: "T003 [P] amended settings tests in tests/unit/core/test_settings.vala"
Task: "T004 [P] amended round tests in tests/unit/core/"
Task: "T005 [P] integration tests in tests/integration/test_difficulty_flow.vala + meson.build"

# Foundational (independent files):
Task: "T007 [P] DifficultyLevel enum in src/dict/difficulty.vala + src/dict/meson.build"
Task: "T011 [P] seed data files + data/oxymot.gresource.xml + data/meson.build"

# After T014, docs can run in parallel with US2 data work (different files):
Task: "T019 bump version/docs (meson.build, packaging/snap/snapcraft.yaml, README.md)"
Task: "T015 [US2] corpus bootstrap (frequency lists, overrides, NOTICE.md)"
```

## Implementation strategy

### MVP First (User Stories 1 & 3)

1. Complete Phase 1: write T001–T005, obtain user approval, observe RED (missing `DifficultyLevel` / `CuratedDictionary` / settings `difficulty` / `Round` difficulty APIs).
2. Complete Phase 2 (T006–T011) → foundation compiles and RED tests start passing.
3. Complete T012–T014 + T018 → **STOP and VALIDATE**: difficulty selectable, persisted, locked mid-round, target draws match the tier, and the target word's definition is displayed during the round (seed data suffices for the MVP demo).

### Incremental Delivery

1. RED tests → approval → foundation proven failing then green.
2. US1+US3 (T012–T014, T018) → test independently (MVP with seed data).
3. US2 (T015–T017) → full validated corpus replaces the seed → test independently (SC-002/SC-003 via `--strict`).
4. T019–T020 → docs, version, full regression; T021 manual IHM when a display is available.

### Notes

- [P] tasks = different files, no dependencies.
- [Story] labels map tasks to spec.md user stories for traceability.
- Verify tests fail before implementing (constitution III); the approval gate before T006 is mandatory.
- Commit after each task or logical group.
- Manual IHM validation must never be reported as performed without evidence.
- Data curation (T015–T017) is the main effort driver: ≥1200 entries total (SC-003); bootstrap from licensed sources, then maintainer review.
