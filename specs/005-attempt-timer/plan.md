# Implementation Plan: Per-Attempt Timer

**Branch**: `005-attempt-timer` | **Date**: 2026-12-29 | **Spec**: [spec.md](spec.md)

## Summary

Add a 60-second time budget per attempt. The core `Round` library gains a per-row attempt state machine (`PENDING / ACTIVE / COMPLETED / EXPIRED`) and a public `expire_current_attempt()` transition: on timeout the attempt is consumed, the row is locked as EXPIRED, the cursor advances, and the round is lost if no attempts remain. The GTK `GamePage` owns the wall-clock countdown (one-second tick, visible remaining time) and calls the core transition on expiry; it freezes any partial input on the expired row with a new `expired` style. The same change implements the user-confirmed spec-003 amendment: the help trigger now counts **consumed** attempts (accepted guesses + timeouts), so help still activates when only 3 attempts remain. Version bump 1.1.0 → 1.2.0 (MINOR, additive).

## Technical Context

**Language/Version**: Vala with the project's existing Meson toolchain
**Primary Dependencies**: GLib/GObject (core, GTK-free), GTK4/libadwaita (UI only), the existing Oxymot core and dictionary libraries (no new dependency)
**Storage**: N/A — no new persisted state, no settings schema change
**Testing**: GLib Test framework; new headless unit suite `test_timeout`, amended `test_help`, new integration suite `test_timeout_flow`; no new automated IHM tests under the temporary constitution exception
**Target Platform**: GNOME desktop, Snap and Flatpak packaging
**Project Type**: Desktop application with core/dictionary libraries and GTK UI
**Performance Goals**: Negligible — one 1-second UI tick and O(1) core transitions (≤ 8 rows, ≤ 10 columns)
**Constraints**: No CLI target or contract; no target/guess/position/partial-input data in logs; game rules (attempt states, timeout transition, help trigger) must live in the core library; core stays GTK-free; expired rows permanently uneditable; countdown visible at all times during an active attempt
**Scale/Scope**: One new enum, one state array, one public core method, one log event, one UI countdown + expired-row rendering, two new test files, one amended test file

## Constitution Check

*GATE: Must pass before Phase 0 research and again after Phase 1 design.*

- **I. Library-First — PASS**: the attempt state machine, the timeout transition, and the amended help trigger are public `Round` API in `liboxymot-core` (GTK-free); `GamePage` only renders state and owns the wall-clock countdown. Game rules remain independently testable headless.
- **II. IHM-Only Game Interface — PASS**: no CLI mode or headless player interface is added; test-only deterministic constructors remain library facilities.
- **III. Test-First for Game Logic — PASS**: `test_timeout`, the `test_help` additions, and `test_timeout_flow` are written, user-approved, and observed RED before implementation. Automated IHM tests remain deferred by the 2026-12-29 user-approved exception; manual IHM validation is documented in quickstart.md and must not be claimed unless performed.
- **IV. Integration Testing — PASS**: `test_timeout_flow` exercises the public round contract end-to-end (mixed guesses/timeouts, help via timeout, loss by timeouts) with the real dictionary; all existing integration suites run as regression.
- **V. Observability — PASS**: one new structured event `attempt_expired` carrying only attempt index and word length. No target, letters, positions, guesses, or partial input is ever logged.
- **VI. Versioning — PASS**: additive, backward-compatible; application version moves from 1.1.0 to 1.2.0 (MINOR). The spec-003 help-trigger amendment changes no existing behavior: without timeouts, consumed attempts equal accepted guesses, so pre-existing rounds behave identically.
- **VII. Simplicity — PASS**: one enum, one state array, one core method, one log event, one UI tick source; the UI `current_row` counter is *removed* (derived from `round.attempts_used`), reducing state instead of adding it.

## Project Structure

### Documentation (this feature)

```text
specs/005-attempt-timer/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── ui.md
└── tasks.md                 # Phase 2 output (/speckit-tasks - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── core/
│   ├── round.vala           # + AttemptState enum, _attempt_states, attempt_state(),
│   │                          #   expire_current_attempt(), help trigger on consumed attempts
│   └── logging.vala         # + log_attempt_expired()
├── dict/                    # unchanged
└── ui/
    ├── game-page.vala       # + countdown label, 1s tick, expiry handling, expired-row
    │                          #   freeze; current_row derived from round.attempts_used
    └── main.vala            # + .cell.expired / .oxymot-timer CSS; version bump in meson.build

tests/
├── unit/core/
│   ├── test_timeout.vala    # new (RED first)
│   ├── test_help.vala       # amended: timeout-counted trigger cases (RED first)
│   └── meson.build          # register test_timeout
└── integration/
    ├── test_timeout_flow.vala  # new (RED first)
    └── meson.build             # register test_timeout_flow
```

**Structure Decision**: existing layout is reused unchanged; the feature touches four source files (round, logging, game-page, main CSS) plus the root `meson.build` version, and adds two test files while amending one. No new library, module, or build target type.

## Phase 0: Research

See [research.md](research.md). Resolved decisions: core/UI split (core owns the attempt state machine and timeout transition; UI owns the wall-clock countdown — no injectable clock in core); per-row `AttemptState` array with `attempt_state(row)` query and current row derived as `attempts_used`; help-trigger amendment implemented by reusing the existing `attempts_used == MAX_ATTEMPTS - 3` equality now that timeouts increment `attempts_used`, with `maybe_reveal_help()` also called from the expiry path; partial input stays a UI concern (frozen with an `expired` CSS class, core never held unsubmitted input); one-second `GLib.timeout_add` countdown with a visible label, stopped on round end and page destroy; single new `attempt_expired` log event; test scope (new unit + integration suites, amended `test_help`, no automated IHM tests); MINOR version bump to 1.2.0. No NEEDS CLARIFICATION remains.

## Phase 1: Design

See [data-model.md](data-model.md), [contracts/ui.md](contracts/ui.md), and [quickstart.md](quickstart.md).

### Core behavior

```text
AttemptState: PENDING | ACTIVE | COMPLETED | EXPIRED   (one per grid row, 0-based)

Round invariant (IN_PROGRESS): exactly one ACTIVE row; its 0-based index == attempts_used.

submit_guess (accepted):  row[attempts_used] = COMPLETED; attempts_used++;
                          if attempts_used < MAX_ATTEMPTS: row[attempts_used] = ACTIVE
                          (win/loss transitions and maybe_reveal_help() unchanged)

expire_current_attempt(): guard status == IN_PROGRESS (else no-op, returns false)
                          row[attempts_used] = EXPIRED; attempts_used++;
                          log_attempt_expired(attempts_used, word_length)
                          if attempts_used >= MAX_ATTEMPTS: status = LOST; log_round_end()
                          else: row[attempts_used] = ACTIVE
                          maybe_reveal_help()   # amended spec-003 trigger: consumed attempts
                          return true

maybe_reveal_help() trigger condition (unchanged text, new semantics):
    attempts_used == MAX_ATTEMPTS - 3   # now counts accepted guesses AND timeouts
```

- `Guess.attempt_index` semantics unchanged: it always equals the 1-based row number of the guess, because every consumed attempt (guess or timeout) advances exactly one row.
- The expired-row input lock is structural: the core API only ever submits to the current attempt, and the UI routes input only to the current row (`attempts_used`); no guard code is needed beyond the existing forward-only cursor.
- Rejected guesses touch nothing: no state change, no attempt consumed, no timer effect (core side).

### IHM contract

`GamePage` adds a countdown label next to the attempts indicator ("Time left: Ns", new `oxymot-timer` CSS class) driven by a one-second `GLib.timeout_add` source. The budget resets to 60 s at construction, after each accepted guess, and after each timeout; a rejected guess leaves it untouched. On expiry the page calls `round.expire_current_attempt()`, keeps any partial letters visible on the row, tags the row cells with the new `expired` CSS class (dimmed, letters still readable), advances, refreshes the attempts label and discovery row (help may have been revealed by the timeout), and emits `round_ended` if the round was lost. The tick source stops when the round leaves `IN_PROGRESS` (self-check each tick, covering win/loss/abandon paths) and on page `destroy`. The UI `current_row` counter is removed: the current row is `round.attempts_used`, a single source of truth shared with the core.

### Test strategy

1. Write `test_timeout` (unit), the `test_help` additions, and `test_timeout_flow` (integration); run them to capture the expected compile/runtime RED before implementation (constitution III).
2. Implement the core changes (`AttemptState`, `expire_current_attempt()`, help trigger on consumed attempts, `log_attempt_expired`), then the `GamePage` countdown/expiry rendering and CSS.
3. Run all headless suites (new + amended + regression) and the manual IHM scenarios from quickstart.md when a display is available. Do not claim manual IHM or packaging validation unless actually executed.

## Complexity Tracking

No constitution violation or additional complexity justification is required. The temporary automated-IHM-test exception is explicitly recorded in constitution 2.0.0 rather than hidden in the plan. The spec-003 amendment is implemented inside this feature's core change (same `attempts_used` counter, same equality) rather than as a separate refactor, because the timeout feature is what gives the amendment its meaning.
