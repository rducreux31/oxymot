# Data Model: Per-Attempt Timer

## AttemptState (new enum, `Oxymot.Core`)

One state per guess-grid row (0-based, fixed size `Round.MAX_ATTEMPTS`):

| State | Meaning |
|---|---|
| `PENDING` | Row not yet reached by the cursor |
| `ACTIVE` | Current row: the player may type and submit; its 60-second budget is running |
| `COMPLETED` | Row consumed by an accepted guess (evaluations displayed) |
| `EXPIRED` | Row consumed by a timeout; permanently uneditable, partial input frozen |

## Round

Existing fields remain unchanged (`target`, `word_length`, `language`, `attempts_used`, `status`, `help_enabled`, `help_position`, `guesses`).

**New stored field**: `AttemptState[] _attempt_states` (size `MAX_ATTEMPTS`), initialized to `PENDING` everywhere except row 0 = `ACTIVE`.

**New public query**: `attempt_state(int row)` — returns the row's state; out-of-range rows return `PENDING`. Read-only, no side effects.

### Round invariant

```text
While status == IN_PROGRESS: exactly one row is ACTIVE, and its 0-based index == attempts_used.
attempts_used counts CONSUMED attempts (accepted guesses + timeouts), 0..MAX_ATTEMPTS.
```

### State transitions

```text
Round start:            row[0] = ACTIVE, all others PENDING

submit_guess accepted:  row[attempts_used] = COMPLETED; attempts_used++
                        if attempts_used < MAX_ATTEMPTS: row[attempts_used] = ACTIVE
                        (win/loss transitions, then maybe_reveal_help() — unchanged)

submit_guess rejected:  no state change, no attempt consumed (FR-010)

expire_current_attempt():  guard: status == IN_PROGRESS, else no-op returning false
                           row[attempts_used] = EXPIRED; attempts_used++
                           log_attempt_expired(attempts_used, word_length)
                           if attempts_used >= MAX_ATTEMPTS:
                               status = LOST; log_round_end("LOST", attempts_used)
                           else:
                               row[attempts_used] = ACTIVE
                           maybe_reveal_help()      # amended spec-003 trigger
                           return true

abandon():              unchanged; attempt states frozen (timer stops in the UI)
```

### Help trigger (amended spec 003, user-confirmed 2026-12-29)

`maybe_reveal_help()` keeps its existing guard text — `attempts_used == MAX_ATTEMPTS - 3` — but `attempts_used` now counts consumed attempts including timeouts, so the trigger fires whenever only 3 attempts remain, however they were consumed. It is called from both `submit_guess` (accepted) and `expire_current_attempt()`, always after win/loss transitions. All other help rules are unchanged (enabled capture, strict half threshold, leftmost never-green position, at most once per round). The equality occurs at most once per round (monotonic counter).

### Guess

Unchanged. `Guess.attempt_index` remains the 1-based row number of the guess: every consumed attempt advances exactly one row, so interleaved timeouts do not shift it. A row consumed by a timeout simply has no `Guess`.

## UI state (`GamePage`)

| Field | Type | Constraint |
|---|---|---|
| Remaining seconds | Integer | 60 at attempt start; decremented once per second; reset on accepted guess and on timeout; untouched by rejected guesses |
| Countdown label | `Gtk.Label` | Visible next to the attempts indicator while a round is IN_PROGRESS; new `oxymot-timer` CSS class |
| Timer source | `GLib.Source` id | One-second `GLib.timeout_add`; removed when the round leaves IN_PROGRESS (self-check each tick) and on page `destroy` |
| Current row | — | **Derived**: `round.attempts_used`; the former `current_row` counter is removed |
| Expired row rendering | CSS class | Partial letters stay visible; cells tagged `expired` (dimmed, readable); row never receives input (forward-only cursor) |

## Settings

Unchanged. This feature adds no preference and no schema key. The 60-second budget is a fixed game rule, not a setting.

## Observability

New structured event `attempt_expired` with fields `ATTEMPT_INDEX` and `WORD_LENGTH` only.
`ATTEMPT_INDEX` is the 1-based row number of the expired attempt (same convention as
`Guess.attempt_index`; equals `attempts_used` after the increment in `expire_current_attempt()`).
No target, letters, positions, guesses, or partial input is logged (constitution V). Existing events are unchanged.
