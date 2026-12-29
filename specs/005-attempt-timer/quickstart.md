# Quickstart Validation: Per-Attempt Timer

## Prerequisites

- Meson, Ninja, Vala, GLib/GTK development files, and the project's existing build dependencies.
- Run commands from `/home/rducreux/Projects/oxymot2` (or the equivalent checkout root).

## Automated validation

```bash
meson setup build --reconfigure
meson compile -C build
meson test -C build --print-errorlogs
```

Expected:

- `test_timeout` (new, unit-core suite) passes: initial attempt states (row 0 ACTIVE, rest PENDING); `expire_current_attempt()` consumes the attempt, marks the row EXPIRED, and activates the next row; the guard returns false and changes nothing once the round is over; expiry on the last attempt ends the round in LOST; help is revealed when the fifth consumed attempt is a timeout and the spec-003 conditions hold, and not revealed when they do not; rejected guesses leave all attempt states unchanged; a guess submitted after an interleaved timeout carries the correct `attempt_index`; `attempts_used` is monotonic.
- `test_help` (amended) passes: all pre-existing cases (five accepted guesses still trigger help exactly as before) plus the new timeout-counted trigger cases.
- `test_timeout_flow` (new, integration suite) passes with the real French dictionary: full rounds mixing accepted guesses and expirations through the public `Round` API — attempt states match an independently computed expectation after each transition, loss by repeated timeouts reveals the loss status, and help via timeout appears in the discovered set.
- All pre-existing suites (`test_word`, `test_scoring`, `test_round`, `test_discovery`, `test_game_flow`, `test_discovery_flow`, `test_settings`, `test_settings_lock`, `test_replay`, `test_help_flow`, dict suites) still pass — in particular `test_round` and `test_help` confirm that rounds without timeouts behave identically to before (constitution VI: no breaking change).

These are headless core/integration tests, not automated IHM tests. The 60-second wall-clock wait is never simulated in automated tests; the core transition is invoked directly.

## Manual IHM validation (required when a display is available)

1. Launch the IHM and start a round. Confirm the **countdown label is visible** next to the attempts indicator at 60 seconds and decreases once per second.
2. Type a partial word and let the minute expire. Confirm the attempt is consumed (attempts indicator advances), the **partial letters remain visible but frozen** on the row with the dimmed `expired` style, and the cursor has moved to the next row with a fresh 60-second budget.
3. On the expired row, type letters, press Backspace and Enter, and click into it. Confirm nothing changes on that row and no guess is submitted from it.
4. Submit a rejected guess (wrong length or unknown word) mid-attempt. Confirm the countdown **continues from where it was** (no reset, no pause) and the rejection message appears as before.
5. Validate an accepted guess before the limit. Confirm the row is colored as before, the cursor advances, and the countdown resets to 60.
6. Let the timer expire on the **last remaining attempt**. Confirm the round ends in a loss and the complete target word is revealed in the end-of-round dialog, exactly as with ordinary attempt exhaustion.
7. Start a round with help enabled, consume four attempts (any mix of guesses and timeouts), then let the fifth attempt expire by timeout with fewer than half of the positions green. Confirm the **help letter is revealed at that moment** in the discovery row.
8. Win a round and abandon another mid-attempt. Confirm the countdown **stops** in both cases and no timer keeps running on the starting page or end-of-round dialog.

Record these scenarios as **not run** if no graphical display is available; do not infer them from headless tests.

## Packaging validation

No packaging change is required by this feature (no new executable, schema key, or resource). Snap/Flatpak builds need only be re-run if the release process requires it; do not claim packaging validation without running the relevant builder.
