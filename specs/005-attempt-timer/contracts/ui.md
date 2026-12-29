# IHM Contract: Per-Attempt Timer

There is intentionally **no CLI contract**. The graphical interface is the only player interface.

This contract amends the GamePage section of `specs/001-oxymot-game/contracts/ui.md`, the discovery-row contract of `specs/004-discovered-letters-row/contracts/ui.md`, and supersedes the help-trigger wording of `specs/003-help-reveal-letter/contracts/ui.md` (trigger now counts consumed attempts, timeouts included — user-confirmed 2026-12-29).

## Game page — countdown

- A **countdown label** is displayed next to the attempts indicator whenever a round is IN_PROGRESS, showing the remaining time of the current attempt (e.g., "Time left: 42s"), with the new `oxymot-timer` style.
- Each attempt has a **60-second budget**. The budget starts when the attempt becomes active: at round start, after an accepted guess, and after a timeout.
- A **rejected guess** (wrong length, not in dictionary, invalid characters) leaves the countdown untouched: no reset, no pause, no extension.
- The countdown **stops** when the round ends (win, loss, or abandon) and when the game page is destroyed; no timer keeps running outside an active round.

## Game page — timeout behavior

- When the budget reaches zero with no validated guess, the attempt is **consumed as lost** and the cursor moves to the next row, which starts a fresh 60-second budget.
- The expired row is **permanently uneditable**: typing, Backspace, and Enter never affect it, and no guess can be submitted from it. This holds structurally — input is routed only to the current row, which only moves forward.
- Any **partial input** present on the row at expiry remains visible but frozen; the row's cells are tagged with the new `expired` style (dimmed, letters still readable), distinguishing it from active, completed, and pending rows.
- If the expired attempt was the **last remaining attempt**, the round ends in a loss and the complete target word is revealed in the end-of-round dialog, exactly as with ordinary attempt exhaustion.
- On expiry the discovery row is refreshed like after an accepted guess: the timeout may have triggered the **help reveal** (see below).

## Help trigger amendment (supersedes spec 003 wording)

- Help is evaluated when only **3 attempts remain**, counting consumed attempts whether they were accepted guesses **or timeouts**, provided the other conditions hold (help enabled, round in progress, fewer than half of the distinct positions green, no earlier help).
- A timeout that consumes the fifth attempt therefore reveals the help letter at that moment if the conditions are met; the letter appears in the same discovery row as before.

## End of round

- Unchanged: a lost round may reveal the complete target in `EndRoundDialog`; an abandoned round keeps it hidden; a won round shows the congratulations message. The countdown is stopped in all cases.

## Logging

One new structured event `attempt_expired` (attempt index and word length only). Existing events are unchanged and must not contain the target, target letters, revealed positions, player guesses, or partial input.

## Validation boundary

Automated tests cover the core attempt state machine and timeout transition (`test_timeout`), the amended help trigger (`test_help`), and the public round contract through full-round flows mixing guesses and timeouts (`test_timeout_flow`), plus all pre-existing suites as regression. Automated IHM tests are temporarily deferred by the user-approved constitution exception; the countdown display, expired-row rendering, and input lock require the manual scenarios in `quickstart.md` and must be reported as not run when no display is available.
