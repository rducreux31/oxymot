# Tasks: Per-Attempt Timer

**Input**: Design documents in `specs/005-attempt-timer/`
**Prerequisites**: constitution 2.0.0; spec.md; plan.md; research.md; data-model.md; contracts/ui.md; quickstart.md

**Organization**: T082–T084 are RED tests (constitution III: tests written → user approved → tests fail → then implement). T085 is the foundational core attempt-state machine. T086 implements User Story 1 (countdown). T087–T088 implement User Story 2 (timeout consumption + line lock, including the user-confirmed spec-003 help-trigger amendment). T089 verifies User Story 3 (last-attempt loss + timer stop). T090 updates documentation and version. T091–T092 validate. Feature 001 tasks are T001–T040; feature 002 T041–T059; feature 003 T060–T072; feature 004 T073–T081; this feature continues at T082. Tests are included because the constitution (principle III) and plan.md mandate test-first for game logic; no automated IHM test task is added under the temporary exception.

**Format**: `[ID] [P?] [Story] Description` — **[P]**: parallelizable (different files, no dependencies); **[Story]**: user story label (US1/US2/US3 from spec.md).

## Phase 1: RED automated tests (no automated IHM tests)

**Purpose**: Prove the new core behavior fails before implementation.

- [X] T082 [P] Add deterministic timeout unit tests in `tests/unit/core/test_timeout.vala` and register the suite in `tests/unit/core/meson.build`; cover `data-model.md` `AttemptState` and `Round` attempt-state rules: fresh round has row 0 `ACTIVE` and all other rows `PENDING`; `Round.attempt_state(row)` returns the row state and out-of-range rows return `PENDING`; `Round.expire_current_attempt()` consumes the attempt, marks the row `EXPIRED`, increments `Round.attempts_used`, and activates the next row; the guard returns false and changes nothing once the round is over (won, lost, abandoned); expiry on the last attempt sets `Round.status` to `LOST`; help is revealed when the fifth consumed attempt is a timeout and the spec-003 conditions hold (`data-model.md` help trigger: consumed attempts including timeouts), and not revealed when they do not; rejected guesses (wrong length, not in dictionary, invalid characters) leave all attempt states and `Round.attempts_used` unchanged; a guess submitted after an interleaved timeout carries the correct `Guess.attempt_index` (1-based row number); `Round.attempts_used` is monotonic; accepted guesses mark their row `COMPLETED` and activate the next row.
- [X] T083 [P] Amend `tests/unit/core/test_help.vala` with timeout-counted trigger cases per the user-confirmed 2026-12-29 amendment (`data-model.md` help trigger): help still triggers after five accepted guesses exactly as before (no behavior change without timeouts), and also triggers when the fifth consumed attempt is a timeout; keep all pre-existing spec-003 threshold, eligibility, and persistence cases unchanged.
- [X] T084 [P] Add real-dictionary integration coverage in `tests/integration/test_timeout_flow.vala` and register it in `tests/integration/meson.build`; play full rounds through the public `Round` API mixing accepted guesses and `Round.expire_current_attempt()` calls, and after each transition assert `Round.attempt_state(row)` for every row matches an independently computed expectation; cover loss by repeated timeouts, help via timeout appearing in the discovered set (`Round.is_discovered`), and rounds without timeouts behaving identically to before.

**Approval gate (constitution III)**: the user must review and explicitly approve the tests written in T082/T083/T084 before the RED check below is recorded and before any implementation task (T085 onward) begins. Phase 2 must not start without this approval.

**Independent RED check**: reconfigure/compile and record the expected failure caused by the missing `Round.AttemptState` / `Round.attempt_state` / `Round.expire_current_attempt` APIs before writing implementation code.

## Phase 2: Foundational (core attempt-state machine)

**Purpose**: Core infrastructure that MUST be complete before User Stories 2 and 3 (and that US1 rendering relies on).

- [X] T085 Implement the attempt-state machine in `src/core/round.vala`: add the `AttemptState` enum (`PENDING / ACTIVE / COMPLETED / EXPIRED` per `data-model.md` `AttemptState`); add the private `AttemptState[] _attempt_states` field (size `Round.MAX_ATTEMPTS`, initialized per `data-model.md` `Round` transition "Round start": row 0 `ACTIVE`, others `PENDING`); add the public read-only query `Round.attempt_state(row)` (out-of-range → `PENDING`, no side effects); maintain the `data-model.md` `Round` invariant (exactly one `ACTIVE` row while IN_PROGRESS, its 0-based index == `Round.attempts_used`) by marking the current row `COMPLETED` and the next row `ACTIVE` on each accepted guess in `Round.submit_guess` (win/loss transitions, help evaluation, and all rejections unchanged). All pre-existing suites must stay green — externally observable behavior is unchanged apart from the new API.

**Checkpoint**: Foundation ready — the core can represent every row state; US1–US3 implementation can begin.

## Phase 3: User Story 1 — one-minute budget per attempt with visible countdown (P1) 🎯 MVP

**Story goal**: each attempt has a 60-second budget that starts when the attempt becomes active, the remaining time is always visible, and rejected guesses never reset it.

**Independent test criteria**: manual IHM scenarios 1, 4, 5 of `quickstart.md` (tracked in T092); T082 state vectors for accepted guesses pass.

- [X] T086 [US1] Implement the countdown in `src/ui/game-page.vala` and `src/ui/main.vala`: add the countdown `Gtk.Label` next to the attempts indicator satisfying `data-model.md` UI-state `Countdown label` (visible while IN_PROGRESS, new `oxymot-timer` CSS class added to `APP_CSS` in `src/ui/main.vala`); drive it with a one-second `GLib.timeout_add` source satisfying `data-model.md` UI-state `Remaining seconds` (60 at attempt start; decremented once per second; reset at construction, after each accepted guess, and after each timeout; untouched by rejected guesses per spec FR-010) and `Timer source` (removed on page `destroy`); remove the UI `current_row` counter and derive the current row from `Round.attempts_used` per `data-model.md` UI-state `Current row` (single source of truth shared with the core; input routing and the row-full guard keep working unchanged).

**Checkpoint**: User Story 1 is fully functional — the countdown is visible, ticks down, resets on each new attempt, and ignores rejected guesses.

## Phase 4: User Story 2 — timeout consumes the attempt and locks the line (P1)

**Story goal**: when the minute elapses, the attempt is lost, the cursor advances, and the expired line can never be filled or modified again; the spec-003 help trigger counts consumed attempts including timeouts.

**Independent test criteria**: T082, T083, T084 pass; manual IHM scenarios 2, 3, 7 of `quickstart.md` (tracked in T092).

- [X] T087 [US2] Implement `Round.expire_current_attempt()` in `src/core/round.vala` per `data-model.md` `Round` transition "expire_current_attempt()": guard `status == IN_PROGRESS` (else no-op returning false); mark the current row `EXPIRED`; increment `Round.attempts_used`; emit the new `log_attempt_expired(attempt_index, word_length)` event added to `src/core/logging.vala` (fields per `data-model.md` Observability: attempt index and word length only — never target, letters, positions, guesses, or partial input); if `Round.attempts_used >= Round.MAX_ATTEMPTS` set `Round.status` to `LOST` and emit `log_round_end`, else activate the next row; then call `maybe_reveal_help()` so the amended `data-model.md` help trigger (consumed attempts including timeouts, user-confirmed 2026-12-29) is evaluated on the expiry path exactly as on the accepted-guess path. Return true when an attempt was consumed.
- [X] T088 [US2] Implement expiry handling in `src/ui/game-page.vala` and `src/ui/main.vala`: when the countdown reaches zero, call `Round.expire_current_attempt()`; keep any partial letters visible on the row and tag its cells with the new `expired` CSS class (added to `APP_CSS` in `src/ui/main.vala`, dimmed but readable) per `data-model.md` UI-state `Expired row rendering` and spec FR-007/FR-008; reset the countdown for the next row; refresh the attempts label and the discovery row (the timeout may have revealed the help letter); emit `round_ended` and hide the Abandon button if the round ended. The expired-row input lock holds structurally (input routes only to the current row, which only moves forward) — add no guard code unless verification finds a gap (constitution VII).

**Checkpoint**: User Stories 1 AND 2 both work — a timeout consumes the attempt, freezes and marks the row, advances the cursor, and can trigger help.

## Phase 5: User Story 3 — timeout on the last attempt ends the round (P2)

**Story goal**: a timeout on the final attempt loses the round and reveals the target; no timer keeps running once the round is over.

**Independent test criteria**: T082/T084 loss-by-timeout vectors pass; manual IHM scenarios 6, 8 of `quickstart.md` (tracked in T092).

- [X] T089 [US3] Verify US3 end-to-end: the last-attempt expiry path of T087 sets `LOST` and the end-of-round dialog reveals the complete target exactly as with ordinary attempt exhaustion; the countdown source stops on every round-end path (win, loss by guess, loss by timeout, abandon from the button or window close) via the per-tick `Round.status` self-check and the `destroy` cleanup of T086, with no timer running on the starting page or end-of-round dialog. Adjust code only if verification finds a gap.

**Checkpoint**: all user stories are independently functional.

## Phase 6: Documentation and version

- [X] T090 Bump the application version 1.1.0 → 1.2.0 (MINOR, additive per constitution VI) in `meson.build`, `packaging/snap/snapcraft.yaml`, and `README.md`; update the README feature list with the per-attempt one-minute timer (visible countdown, timeout consumes the attempt and locks the line) and the amended help trigger (activates when 3 attempts remain, timeouts included), and reference `specs/005-attempt-timer/` alongside the existing feature directories.

## Phase 7: Validation and final review

- [X] T091 Reconfigure, compile, and run all headless tests with `meson test -C build --print-errorlogs` (new suites T082–T084 plus all pre-existing suites as regression — notably `test_round` and `test_help` confirming rounds without timeouts behave identically); run `glib-compile-schemas --strict --dry-run data`; record results and explicitly note any validation not performed.
- [ ] T092 Perform the manual IHM validation scenarios in `specs/005-attempt-timer/quickstart.md` (countdown visible and ticking; timeout freezes and marks the row with partial input preserved; expired-row input lock; rejected-guess countdown neutrality; reset on accepted guess; last-attempt timeout loss with target reveal; help revealed via timeout; timer stop on win/abandon) when a graphical display is available, and record results only with evidence. This task satisfies the constitution principle III manual-validation MUST; do not mark it complete until actually performed or explicitly deferred by user decision.

## Dependencies and execution order

```text
T082 + T083 + T084 (RED, parallel) → approval gate → T085 → T086 → T087 → T088 → T089 → T091 → T092
                                       (T090 docs/version: independent files,
                                        may run in parallel after T088)
```

T082, T083, T084 may be written in parallel (different files). T085 supplies the `Round.AttemptState` / `Round.attempt_state` API required by the T082 vectors, so it is sequential after the RED check. T086 (UI countdown) requires T085 (current row derived from `Round.attempts_used`, attempt states for rendering). T087 supplies `Round.expire_current_attempt()` required by T088, so they are sequential despite touching different files. T089 is a verification task running after T088. T090 touches only documentation/packaging files and may proceed in parallel with T089. T091 requires T085–T089 complete. T092 remains open until manual IHM validation is actually performed or explicitly deferred by user decision. No task adds a CLI or automated IHM test.

## Parallel examples

```text
# RED tests (independent files):
Task: "T082 [P] unit tests in tests/unit/core/test_timeout.vala + tests/unit/core/meson.build"
Task: "T083 [P] amended help tests in tests/unit/core/test_help.vala"
Task: "T084 [P] integration tests in tests/integration/test_timeout_flow.vala + tests/integration/meson.build"

# After T088, verification and docs can run in parallel (different files):
Task: "T089 [US3] verify last-attempt loss and timer stop (src/ui/game-page.vala + test runs)"
Task: "T090 bump version/docs (meson.build, packaging/snap/snapcraft.yaml, README.md)"
```

## Implementation strategy

### MVP First (User Story 1)

1. Complete Phase 1: write T082–T084, obtain user approval, and observe RED (missing `Round.AttemptState` / `Round.expire_current_attempt`).
2. Complete T085 (core state machine) then T086 (countdown) → run T082 accepted-guess vectors green.
3. **STOP and VALIDATE**: User Story 1 independently testable — visible countdown, per-attempt budget, rejected-guess neutrality.

### Incremental Delivery

1. RED tests → foundation proven failing.
2. T085 foundation → core can represent all row states.
3. US1 (T086) → test independently (MVP).
4. US2 (T087–T088) → timeout consumption, line lock, help via timeout → test independently.
5. US3 (T089) → verify last-attempt loss and timer stop → test independently.
6. T090–T091 → docs, version, full regression; T092 manual IHM when a display is available.

### Notes

- [P] tasks = different files, no dependencies.
- [Story] labels map tasks to spec.md user stories for traceability.
- Verify tests fail before implementing (constitution III).
- Commit after each task or logical group.
- Manual IHM validation must never be reported as performed without evidence.
