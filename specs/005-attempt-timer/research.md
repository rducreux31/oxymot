# Research: Per-Attempt Timer

**Date**: 2026-12-29

## Decision: core/UI split — core owns the rules, UI owns the wall clock

The core `Round` library gains the attempt state machine and a public `expire_current_attempt()` transition (consume attempt, lock row, advance, loss on last attempt, help evaluation). The GTK `GamePage` owns the 60-second countdown (one-second `GLib.timeout_add` tick, visible remaining time) and calls `expire_current_attempt()` when the budget reaches zero. No clock is injected into the core.

**Rationale**: constitution I requires game rules to live in the GTK-free core so they are verifiable by automated tests. The rule "a timeout consumes the attempt and locks the row" is fully headless-testable by calling `expire_current_attempt()` directly; only the *measurement* of 60 seconds is inherently a wall-clock concern, and the existing codebase already keeps all GLib main-loop/GTK concerns in `src/ui/`. Injecting a clock into `Round` would add a test-only seam and mutable time state to the core for no rule that needs it (constitution VII).

**Alternatives considered**: injectable clock/time source in `Round` (rejected: complexity without a rule that needs simulated time — the transition itself is the testable unit); core-owned deadline using GLib timeouts (rejected: pulls main-loop dependencies into the core library and still would not make wall-clock waiting headless-testable); UI-only implementation with no core API (rejected: violates constitution I — the timeout/lock/loss rules would live in the IHM and be untestable headless).

## Decision: per-row attempt state array with a derived current row

`Round` stores one `AttemptState` (`PENDING / ACTIVE / COMPLETED / EXPIRED`) per grid row (fixed size `MAX_ATTEMPTS`), exposed read-only via `attempt_state(row)`. The current row's 0-based index is always `attempts_used` while the round is IN_PROGRESS, because every consumed attempt — accepted guess or timeout — advances exactly one row. The UI drops its own `current_row` counter and derives the row from `round.attempts_used`.

**Rationale**: a per-row enum is the minimal representation that distinguishes all four spec states (spec data-model → Attempt) and gives the UI everything it needs to render pending/active/completed/expired rows. Deriving the current row from `attempts_used` removes a duplicated counter that could drift from the core (the exact class of bug the constitution's simplicity principle targets). `Guess.attempt_index` keeps its meaning (1-based row number) with no change.

**Alternatives considered**: a list of expired row indices only (rejected: cannot distinguish PENDING from ACTIVE, and completed rows would need guess lookups); deriving row states from `guesses` alone (rejected: ambiguous — a row with no guess can be PENDING or EXPIRED); keeping the UI `current_row` counter in sync manually (rejected: two sources of truth for one fact).

## Decision: help-trigger amendment via the existing `attempts_used` equality

The spec-003 amendment (user-confirmed 2026-12-29: help must activate whenever only 3 attempts remain, timeouts included) is implemented by keeping `maybe_reveal_help()`'s existing condition `attempts_used == MAX_ATTEMPTS - 3` and simply (a) incrementing `attempts_used` in `expire_current_attempt()` and (b) calling `maybe_reveal_help()` from the expiry path as well as the accepted-guess path. No new counter, no new trigger formulation.

**Rationale**: `attempts_used` already means "consumed attempts" everywhere else (attempts label, loss condition, `Guess.attempt_index`); the old spec-003 wording ("5 accepted guesses") was only equivalent to "3 attempts remaining" because timeouts did not exist. Once timeouts increment the same counter, the existing equality *is* the amended rule. The equality can occur only once per round (monotonic counter), preserving the spec-003 edge case that the trigger moment is unique. Without timeouts, consumed == accepted, so all pre-existing behavior and tests are unchanged (constitution VI: no breaking change).

**Alternatives considered**: a separate `consumed_attempts` counter (rejected: duplicates `attempts_used` and invites drift); a "3 attempts remaining" reformulation `MAX_ATTEMPTS - attempts_used == 3` (rejected: identical semantics, no benefit); triggering help on every subsequent event once 3 attempts remain (rejected: contradicts the spec-003 unique-trigger-moment edge case and could reveal help late).

## Decision: partial input stays a UI concern, frozen with an `expired` style

Unsubmitted partial input has always lived only in `GamePage` (`current_input` + cell labels); the core has never seen it. On timeout the UI keeps the partial letters displayed on the row, tags the cells with a new `expired` CSS class (dimmed but readable), and moves on. The core stores nothing about partial input.

**Rationale**: spec FR-008 requires the partial entry to remain visible but frozen — a rendering concern over UI-owned state. Keeping the core unaware of unsubmitted input preserves the existing core/UI boundary (the core only ever receives validated guesses) and avoids widening the core API. The lock itself is structural: input is routed only to the current row, which only moves forward.

**Alternatives considered**: core stored the partial input on expiry (rejected: core never held unsubmitted input; wide API change for a display rule); clearing the partial input on timeout (rejected: contradicts spec FR-008 and the project principle allowing guess-history display); an explicit input-blocking guard on expired rows (rejected: guards against something the forward-only cursor already prevents, constitution VII).

## Decision: one-second countdown tick with a visible label, stopped on round end and destroy

`GamePage` runs a `GLib.timeout_add(1000, ...)` source that decrements a remaining-seconds counter and updates a label next to the attempts indicator. The budget resets to 60 at construction, after each accepted guess, and after each timeout; rejected guesses do not touch it (spec FR-010). Each tick first checks `round.status != IN_PROGRESS` and stops the source (covers win, loss, and abandon paths without rewiring `main.vala`); the page also removes the source on `destroy`.

**Rationale**: spec FR-003 requires the remaining time to be visible at all times, so a one-shot 60-second timer without display is insufficient. One-second granularity matches the display resolution and keeps the tick cost negligible. The status self-check per tick is the minimal stop condition that covers every round-end path (submit win/loss, timeout loss, abandon from the button or window close) without touching navigation code.

**Alternatives considered**: `Gtk.Widget` tick callback / frame clock (rejected: overkill for 1-second granularity); one-shot 60 s timer plus separate display timer (rejected: two sources to keep in sync); stopping the timer only in `submit_current` (rejected: misses the abandon and timeout-loss paths).

## Decision: single new log event `attempt_expired`

Add `log_attempt_expired(attempt_index, word_length)` to `logging.vala`, emitted by `expire_current_attempt()`. Fields: attempt index and word length only.

**Rationale**: constitution V requires structured logging of game transitions; a timeout is a new first-class transition (attempt consumed without a guess). The field set mirrors `log_guess_accepted` and cannot leak target letters, positions, guesses, or partial input.

**Alternatives considered**: no new event (rejected: the transition would be invisible in logs, weakening observability); reusing `log_guess_accepted` (rejected: factually wrong — no guess was made); logging the partial input or expired-row content (forbidden by constitution V).

## Decision: testing and logging scope

RED tests first (constitution III): a new unit suite `tests/unit/core/test_timeout.vala` (state machine, expiry transition, guards, loss on last attempt, help via timeout, attempt_index after interleaved timeouts), amendments to `tests/unit/core/test_help.vala` (timeout-counted trigger cases), and a new integration suite `tests/integration/test_timeout_flow.vala` (full rounds mixing guesses and expirations through the public API with the real dictionary). No automated IHM tests under the temporary constitution exception; rendering and countdown behavior are covered by manual scenarios in `quickstart.md`.

**Alternatives considered**: unit tests only (rejected: constitution IV requires integration coverage for library contracts); automated IHM tests (deferred by the user-approved 2026-12-29 exception); simulating the 60-second wait in tests (rejected: the core transition is invoked directly; wall-clock waiting is a UI concern validated manually).

## Decision: versioning

Application version moves from 1.1.0 to 1.2.0 (MINOR): the feature is additive and backward-compatible. The spec-003 help-trigger amendment breaks no existing behavior — without timeouts, consumed attempts equal accepted guesses, so all pre-existing rounds behave identically.

**Alternatives considered**: leaving the version unchanged (rejected: user-visible feature addition warrants a MINOR bump); MAJOR bump (rejected: no existing interface or behavior is removed or broken).
