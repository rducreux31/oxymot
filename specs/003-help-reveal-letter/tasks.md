# Tasks: Optional Help Reveal

**Input**: Design documents in `specs/003-help-reveal-letter/`
**Prerequisites**: constitution 2.0.0; spec.md; plan.md; data-model.md; contracts/ui.md

**Organization**: T060–T061 establish the IHM-only governance and remove the CLI. T062–T063 are RED tests. T064–T067 implement core, settings, and IHM. T068–T071 update documentation and validate. T072 tracks the residual manual IHM and packaging validation. Feature 001 tasks are T001–T040; feature 002 tasks are T041–T059.

## Phase 1: Setup and governance

**Purpose**: Align governance and active design with the user's confirmed IHM-only scope.

- [x] T060 Update `.specify/memory/constitution.md` and `specs/003-help-reveal-letter/{spec.md,plan.md,research.md,data-model.md,contracts/ui.md,quickstart.md}` for IHM-only play, strict distinct-position help, leftmost reveal, starting-page-only checkbox, clarified display/privacy, and temporary manual-IHM validation.

## Phase 2: Foundational CLI removal

**Purpose**: Remove the existing player-facing CLI before implementing the feature; no CLI replacement is permitted.

- [x] T061 Delete `src/cli/main.vala`, `src/cli/meson.build`, and `tests/integration/test_cli.vala`; remove CLI wiring from `src/meson.build` and `tests/integration/meson.build`; withdraw `specs/003-help-reveal-letter/contracts/cli.md` and active CLI scenarios while marking historical 001/002 CLI material as withdrawn.

**Checkpoint**: the build contains no CLI source, target, test, or active CLI contract.

## Phase 3: RED automated tests (no automated IHM tests)

**Purpose**: Prove the new core/settings behavior fails before implementation.

- [x] T062 [P] Add deterministic help tests in `tests/unit/core/test_help.vala` and register them in `tests/unit/core/meson.build`; cover `data-model.md` `Round.help_enabled` and `Round.help_position`, disabled/default behavior, exact trigger, lengths 7/8/9/10 boundaries, distinct positions, leftmost selection, duplicate letters, no double count, fifth-guess win, four guesses, rejected guesses (FR-012: no attempt consumed, no trigger), persistence, abandon, and `Round.with_target` validation.
- [x] T063 [P] Add real-dictionary/settings integration coverage in `tests/integration/test_help_flow.vala`, extend `tests/integration/test_settings.vala`, and register tests in `tests/integration/meson.build`; cover `data-model.md` `Settings.help_enabled`, default false, persistence/reset, and round-start capture despite later settings changes.

**Independent RED check**: reconfigure/compile and record the expected failure caused by missing help APIs/schema before writing implementation code.

## Phase 4: User Story 1 — option captured at round start

**Story goal**: the starting-page preference defaults off and is immutable for each launched round.

**Independent test criteria**: T063 passes; existing settings lock/replay suites remain green; manual IHM later confirms checkbox location and absence during play.

- [x] T064 [US1] Implement `data-model.md` `Round.help_enabled` and `Round.help_position` plus the test-only `Round.with_target` constructor in `src/core/round.vala`; add `data-model.md` `Settings.help_enabled`, the `help-enabled` schema key in `data/org.oxymot.gschema.xml`, and reset support in `src/core/settings.vala`.
- [x] T065 [US1] Add the starting-page-only checkbox in `src/ui/starting-page.vala` and pass the captured preference through `OxymotApplication.start_round()` in `src/ui/main.vala`; do not add any mid-round setting.

## Phase 5: User Story 2 — one deterministic hint

**Story goal**: after five accepted guesses, an enabled active round below the strict distinct-position threshold reveals one leftmost eligible letter exactly once.

**Independent test criteria**: T062 and T063 pass, including every boundary and persistence vector.

- [x] T066 [US2] Implement distinct-position counting, post-win/loss trigger evaluation, leftmost position-based selection, and metadata-only help logging in `src/core/round.vala` and `src/core/logging.vala`, satisfying `data-model.md` `Round.help_position`.
- [x] T067 [US2] Add the initially hidden, dedicated hint row directly above the grid in `src/ui/game-page.vala`; display only the revealed letter with correct styling, preserve it unchanged, and do not alter input or history. No automated IHM test task is added under the temporary exception.

## Phase 6: User Story 3 — display privacy and history

**Story goal**: only the help letter is added during play; complete target appears only after loss and player history remains visible.

**Independent test criteria**: core abandon/loss tests pass; manual IHM scenarios verify dialog and history rendering when run.

- [x] T068 [US3] Verify `src/ui/end-round-dialog.vala` retains loss-only target revelation and abandon privacy.

## Phase 7: Documentation and release cleanup

- [x] T069 Update `README.md`, `meson.build`, `packaging/snap/snapcraft.yaml`, and `src/dict/dictionary.vala` for application version 1.0.0 and IHM-only operation; add withdrawal notices to historical feature 001/002 documents containing active CLI instructions; remove obsolete CLI comments from `src/core/logging.vala` and `tests/unit/core/test_scoring.vala` (consolidated from T068).

## Phase 8: Validation and final review

- [x] T070 Reconfigure, compile, and run all headless tests with `meson test -C build --print-errorlogs`; run available static/reference checks and record that manual IHM was not performed in this session and that Snap/Flatpak tools were unavailable.
- [x] T071 Review the final changes against every clarified requirement and generate a diff against `/tmp/oxymot2-before-20261229-153744`, excluding generated `build/` and `.vibe/` noise.

- [x] T072 Perform the manual IHM validation scenarios in `quickstart.md` (starting-page-only checkbox, hint row display and persistence, loss-only target revelation, abandon privacy, history visibility) when a graphical display is available, and run Snap/Flatpak packaging builds when `snapcraft`/`flatpak-builder` are available; record results only with evidence. This task satisfies the constitution principle III manual-validation MUST and SC-006; do not mark it complete until actually performed or explicitly deferred by user decision.

## Dependencies and execution order

```text
T060 → T061 → T062 + T063 (RED) → T064 → T065
                                      ↘ T066 → T067 → T068
T069 → T070 → T071 → T072 (manual IHM + packaging, when display/tools available)
```

T062 and T063 may be written in parallel. T064 supplies APIs required by T066; T065 and T066 touch different files and may proceed in parallel after T064. No task adds a CLI or automated IHM test. T072 remains open until the manual IHM and packaging validation are actually performed or explicitly deferred by user decision.

## Implementation strategy

Deliver the IHM-only migration and RED tests first, then the smallest core/settings implementation, then the checkbox and hint row. Run the complete headless suite after each integrated increment. Manual IHM and packaging validation remain explicit follow-up checks and must never be reported as performed without evidence.

## Validation record — 2026-12-29

- RED observed before implementation: compilation failed on the missing `Round.with_target`, `Round.help_enabled`, `Round.help_position`, `Round.correctly_placed_count()`, and `Settings.help_enabled` APIs.
- Meson reconfiguration and compilation passed with project version 1.0.0.
- `meson test -C build --print-errorlogs`: **12/12 suites passed**.
- `glib-compile-schemas --strict --dry-run data`: passed.
- Introspected build targets and source/test paths contain no CLI target or CLI source/test files.
- Independent read-only review found no actionable source, test, build, or active-document issue.
- **Manual IHM validation was not performed in this session.** `flatpak-builder` and `snapcraft` were unavailable, so Snap/Flatpak builds were not run. Rendering, navigation, dialog/history privacy, and packaged contents remain residual validation items, tracked as open task T072.

## Validation record — 2026-12-29 (session 2, `/speckit-implement`)

- Re-verified: `meson compile -C build` clean (no work to do); `meson test -C build --print-errorlogs` **12/12 suites passed**; `glib-compile-schemas --strict --dry-run data` passed; `src/cli/` absent; binary at `build/src/ui/oxymot`.
- **Manual IHM validation initiated**: application launched on the user's Wayland display (`DISPLAY=:0`) with `GSETTINGS_SCHEMA_DIR=/tmp/oxymot-schemas` (schema compiled from `data/org.oxymot.gschema.xml`). Process confirmed running with no startup errors. The 7 quickstart.md scenarios are **awaiting performance by the user**; results must be recorded only with user-reported evidence. T072 remains open.
- **Packaging validation deferred by explicit user decision**: `snapcraft`, `flatpak-builder`, and `flatpak` are not installed; Snap/Flatpak builds were not run and are recorded as deferred, not performed.

## Validation record — 2026-12-29 (session 3, manual IHM results + deferrals)

- **Manual IHM validation performed by the user** on the app launched from `build/src/ui/oxymot` (Wayland display `DISPLAY=:0`, `GSETTINGS_SCHEMA_DIR=/tmp/oxymot-schemas`). User-reported results, **all PASS**:
  - Starting-page help checkbox unchecked by default; no help control on the game page (scenarios 1-2).
  - Help enabled: no letter shown immediately; checkbox absent during play (scenario 3).
  - After 5 accepted guesses: one hint row directly above the grid showing only the leftmost eligible letter, styled as correct (scenario 4).
  - Later guesses: hint unchanged, input still works, no second help letter (scenario 5).
  - Loss after a hint: complete target shown only in the end-of-round loss dialog; abandon: complete target stays hidden (scenario 6, loss/abandon parts).
  - Accepted guesses remain visible in history (scenario 7).
- **Deferred by explicit user decision** (recorded, not performed): winning on the fifth guess, win-dialog rendering, and the boundary case « ≥ half of distinct positions green after 5 guesses → no hint ». The core logic for these is covered by automated tests (T062, `test_help`); only the IHM rendering of the win flow remains manually unvalidated.
- **Packaging deferred by explicit user decision** (session 2): Snap/Flatpak builds not run, tools unavailable.
- T072 closure gate satisfied: every part was either performed with user-reported evidence or explicitly deferred by user decision.
