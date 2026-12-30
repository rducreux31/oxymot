# Implementation Plan: Difficulty Modes & Curated Dictionary

**Branch**: `008-difficulty-modes` | **Date**: 2026-12-30 | **Spec**: [spec.md](spec.md)

## Summary

Add three difficulty levels (Easy / Medium / Hard) selected on the starting page, and replace the target-word source with a project-owned curated dictionary in which every word carries a definition that must not contain the word itself. Technically: a new versioned dictionary format (v2, tab-separated `WORD<TAB>TIER<TAB>definition`) loaded by the existing `liboxymot-dict` library alongside the current v1 lists — which are retained as guess-acceptance lists only (user-confirmed FR-008); a new `difficulty` GSettings key with the same mid-round lock pattern as `language`; `Round` gains a difficulty parameter and picks targets from the curated entries matching (language, length, tier); the definition is displayed on the game page throughout the round (user-confirmed 2026-12-30) and remains in `EndRoundDialog` on win/loss (never in the abandon dialog). The French v1 acceptance list is also regenerated from the **MPL 2.0 Dicollecte mirror** (LibreOffice/dictionaries), dropping the GPL-3.0 LouanBen/wordle-fr deviation (FR-015, user-confirmed 2026-12-30, research R-12). Version bump 1.3.0 → 1.4.0 (MINOR, additive).

## Technical Context

**Language/Version**: Vala with the project's existing Meson toolchain; Python 3 for the build-time dictionary preparation/validation scripts (existing `scripts/prepare-dictionaries` pattern)
**Primary Dependencies**: GLib/GObject (core, GTK-free), GTK4/libadwaita (UI only), existing Oxymot core and dictionary libraries (no new runtime dependency)
**Storage**: Bundled GResource data files (`data/dictionaries/`), GSettings for the new `difficulty` key; no new persisted runtime state
**Testing**: GLib Test framework; new headless unit suites (`test_curated_dictionary`, `test_difficulty`), amended `test_settings`/round-style suites, new integration suite `test_difficulty_flow`; dictionary validation executed by the preparation script (SC-002); no automated IHM tests under the temporary constitution exception — manual IHM validation documented in quickstart.md
**Target Platform**: GNOME desktop, Snap and Flatpak packaging
**Project Type**: Desktop application with core/dictionary libraries and GTK UI
**Performance Goals**: Negligible — curated dictionary is ≥1200 entries (SC-003); loading and O(1) lookups are trivial next to the existing ~200k-word acceptance lists
**Constraints**: No CLI target or contract; no target word, definition, letters, positions, or guesses in logs; game rules (tier filtering, target selection) must live in GTK-free libraries; core stays GTK-free; difficulty locked mid-round; dictionary format versioned (constitution VI); all bundled dictionary data under public-distribution-compatible licenses with attribution in NOTICE.md (FR-015 — French list regenerated from the MPL 2.0 Dicollecte mirror, GPL-3.0 source dropped)
**Scale/Scope**: 2 new data files (fr/en curated, ≥1200 entries total per SC-003), 1 new GSettings key, 1 new format version, ~4 amended source files, ~2 new + ~3 amended test files, 1 extended preparation script, definition display on the game page and in the end-round dialog

## Constitution Check

*GATE: Must pass before Phase 0 research and again after Phase 1 design.*

- **I. Library-First — PASS**: tier filtering, target selection, definition lookup, and entry validation are public API of `liboxymot-dict` / `liboxymot-core` (GTK-free), independently testable headless. The UI only renders state.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface; the preparation/validation scripts are maintainer build-time tools, not player interfaces (same status as the existing `scripts/prepare-dictionaries`).
- **III. Test-First for Game Logic — PASS (planned)**: new and amended headless tests are written, user-approved, and observed RED before implementation. Automated IHM tests remain deferred by the 2026-12-29 user-approved exception; manual IHM validation is documented in quickstart.md and must not be claimed unless performed.
- **IV. Integration Testing — PASS (planned)**: `test_difficulty_flow` exercises the public round contract end-to-end (per-tier target draws, deterministic targets, settings lock, definition exposure at round end) with the real curated data; all existing integration suites run as regression. Settings schema change covered by amended `test_settings`.
- **V. Observability — PASS**: `log_round_start` gains only a `difficulty` field (level name, not secret); `log_dictionary_loaded` gains curated entry counts. No target word, definition, letters, positions, or guesses are ever logged (FR-013). Player-display rules are unchanged: the target word itself is still revealed only at round end (win/loss); the definition shown during play never contains the target word (FR-007), so it does not reveal the word.
- **VI. Versioning — PASS**: new versioned dictionary format v2 ships alongside v1 (v1 files retained as acceptance lists — no breaking removal); new additive GSettings key with default `medium` preserves existing behavior for users who never open settings; application version 1.3.0 → 1.4.0 (MINOR).
- **VII. Simplicity — PASS**: one new settings key, one new data-file format, one enum, tier filtering reuses the existing per-length list pattern; no new library or build target type. The curation effort is data work, not code complexity.

## Project Structure

### Documentation (this feature)

```text
specs/008-difficulty-modes/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── dictionary-format.md   # v2 curated format + v1 acceptance-list role
│   ├── settings.md            # + difficulty key
│   └── ui.md                  # + difficulty selector, definition display
└── tasks.md                   # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
data/
├── dictionaries/
│   ├── fr.txt, en.txt         # v1 files — guess-acceptance lists only; fr.txt REGENERATED
│   │                          #   from Dicollecte MPL 2.0 via LibreOffice/dictionaries mirror
│   │                          #   (R-12, FR-015), en.txt unchanged (Unlicense)
│   ├── fr-curated.txt         # NEW format v2: word + tier + definition (FR-005..FR-010)
│   ├── en-curated.txt         # NEW format v2
│   └── NOTICE.md              # + attribution for frequency lists & definitions (CC BY-SA)
├── org.oxymot.gschema.xml     # + difficulty key (choices easy/medium/hard, default medium)
└── oxymot.gresource.xml       # + curated file resources

scripts/
├── prepare-dictionaries       # unchanged (v1 acceptance lists)
└── prepare-curated.py         # NEW: build + validate curated v2 files (FR-007, SC-002, SC-003)

src/
├── dict/
│   ├── dictionary.vala       # v1 loader unchanged; kept as guess-acceptance list
│   ├── curated-dictionary.vala # NEW: CuratedDictionary class (format v2 loader, tier
│   │                          #   filter, definition lookup)
│   ├── difficulty.vala       # NEW: DifficultyLevel enum + GSettings string mapping
│   └── meson.build           # register new file
├── core/
│   ├── round.vala             # + difficulty parameter; target drawn from curated
│   │                          #   (language, length, tier); with_target validates tier
│   ├── settings.vala          # + difficulty get/set (same lock pattern as language)
│   └── logging.vala           # + difficulty field on round_start; curated counts
└── ui/
    ├── starting-page.vala     # + difficulty selector (Easy/Medium/Hard), locked mid-round
    ├── end-round-dialog.vala  # + definition display on win/loss; never on abandon
    └── game-page.vala         # pass difficulty through to Round construction; + definition
                               #   display during the round (FR-012)

tests/
├── unit/dict/
│   ├── test_curated_dictionary.vala  # NEW (RED first): v2 parsing, tier filter,
│   │                                   #   definition lookup, validation rules
│   └── test_difficulty.vala           # NEW (RED first): enum mapping
├── unit/core/
│   ├── test_settings.vala             # amended: difficulty persistence/default (RED first)
│   └── test_round.vala (or equivalent) # amended: tier-constrained target draw (RED first)
└── integration/
    └── test_difficulty_flow.vala      # NEW (RED first): end-to-end per-tier rounds,
                                      #   difficulty lock mid-round, definition exposure
```

**Structure Decision**: existing layout is reused; the feature adds one new source file (`difficulty.vala`), one new library class (`CuratedDictionary` in `curated-dictionary.vala`), one new maintainer script, two new data files, and amends settings/round/logging/UI. No new library, module, or build target type.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: curated format v2 (TSV `WORD<TAB>TIER<TAB>definition`, header `# oxymot-dictionary-format: 2`, definition kept in original script for display, word normalized A–Z 7–10); "definition must not contain the word" implemented as whole-word token match after normalization (substring matching rejected — false positives); tier assignment at preparation time from frequency-ranked lists (fr: Lexique383 CC BY-SA 4.0; en: open frequency list) with maintainer per-word override, Hard covering low-frequency/sustained words; definitions bootstrapped from Wiktionary (CC BY-SA 4.0, attribution in NOTICE.md) then maintainer-reviewed; v1 lists retained as guess-acceptance lists (user-confirmed FR-008), with the French list regenerated from the MPL 2.0 Dicollecte mirror via LibreOffice/dictionaries (R-12, user-confirmed 2026-12-30 — drops the GPL-3.0 LouanBen/wordle-fr deviation, hunspell expansion via `unmunch` at preparation time); new `difficulty` GSettings key default `medium` with the existing mid-round lock pattern; `Round` takes difficulty and draws from curated entries matching (language, length, tier); definition shown on the game page during the whole round (user-confirmed 2026-12-30) and on win/loss at round end, never in the abandon dialog; logging extended with non-secret fields only; MINOR bump to 1.4.0. No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/dictionary-format.md](contracts/dictionary-format.md), [contracts/settings.md](contracts/settings.md), [contracts/ui.md](contracts/ui.md), and [quickstart.md](quickstart.md).

### Core behavior

```text
DifficultyLevel: EASY | MEDIUM | HARD   (GSettings strings "easy"/"medium"/"hard", default "medium")

CuratedDictionary (format v2, per language):
  entries: word -> { tier, definition }
  by_length_tier: (length, tier) -> [words]     # uniform random target draw
  pick_target(length, tier) throws NO_WORDS_FOR_LENGTH_TIER
  definition_of(word) -> string

Round(lang, length, difficulty, curated, acceptance, ...):
  target = curated.pick_target(length, difficulty)     # FR-011
  submit_guess: membership checked against ACCEPTANCE list (FR-008, unchanged behavior)

Round.with_target(..., difficulty, target_word):
  deterministic test constructor; validates target is in curated entries
  for (language, length, difficulty)                    # keeps tests honest about tiers

During the round:
  game page shows curated.definition_of(target) from round start to round end (FR-012,
  user-confirmed 2026-12-30) — the clue from which the player deduces the word
End-of-round:
  WIN or LOST  -> EndRoundDialog shows target word + curated.definition_of(target)
  ABANDONED    -> end dialog shows neither target nor definition (R-08; the definition
                  was already visible during play)
```

- Difficulty is captured once at round construction, like `help-enabled`; the mid-round lock is structural (UI exposes no settings controls during a round), same pattern as `language`.
- Preparation-time validation (`scripts/prepare-curated.py`) enforces FR-006/007/009/010 and SC-002/SC-003: format, normalization, tier present, definition present, whole-word non-containment of the defined word, ≥50 entries per (language, tier, length). A file failing validation is not bundled.
- Logging: `log_round_start(lang, length, difficulty)`; `log_dictionary_loaded` reports acceptance and curated counts separately. No word or definition content is ever logged.

### Test strategy

1. Write `test_curated_dictionary`, `test_difficulty`, the `test_settings`/`test_round` amendments, and `test_difficulty_flow`; run them to capture the expected compile/runtime RED before implementation (constitution III).
2. Implement the dict-layer changes (format v2 loader, `DifficultyLevel`, tier-filtered draw, definition lookup), then core (settings key, round difficulty, logging), then UI (selector, definition display), then the data files via `scripts/prepare-curated.py`.
3. Run all headless suites (new + amended + regression) and the manual IHM scenarios from quickstart.md when a display is available. Do not claim manual IHM or packaging validation unless actually executed.

## Complexity Tracking

No constitution violations; table not required. The one notable trade-off — keeping the ~200k-word v1 lists as acceptance lists alongside the small curated dictionary — is user-confirmed (FR-008) and avoids rejecting legitimate guesses; it reuses existing files and loaders rather than adding a new mechanism.
