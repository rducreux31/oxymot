# IHM Contract: Persistent Discovered-Letters Row

There is intentionally **no CLI contract**. The graphical interface is the only player interface.

This contract amends the GamePage section of `specs/001-oxymot-game/contracts/ui.md` and supersedes the hint-row behavior of `specs/003-help-reveal-letter/contracts/ui.md`.

## Game page — discovery row

- The existing hint row (feature 003) is reused as the **discovery row**: exactly N cells (N = word length), directly above the guess grid, each cell aligned with its grid column, below the attempts indicator.
- The row is **visible at all times** while the game page is shown, including at round start with all cells empty. It is never hidden.
- After each **accepted** guess, and once at page construction, every cell is refreshed from the round: when `Round.is_discovered(col)` holds, the cell shows the target letter at that position with the existing correct-position (green) style; otherwise the cell is empty.
- Discovered letters persist unchanged until the end of the round; later guesses never remove, move, or replace them.
- The **help-revealed letter** (feature 003) appears in this same row at its position, with the same style as player-discovered letters. No separate or additional hint row is displayed.
- Rejected guesses leave the row unchanged.
- The row is **read-only**: its cells are non-focusable labels; keyboard input (A–Z, Enter, Backspace) affects only the current guess row of the main grid. The row never accepts text entry, focus for editing, or selection.
- The row never submits guesses, consumes attempts, or triggers win/loss/help transitions by itself.
- The row never reveals the complete target during an active round; only discovered positions are shown.

## End of round

- Unchanged: a lost round may reveal the complete target in `EndRoundDialog`; an abandoned round keeps it hidden; a won round shows the congratulations message. On a win, the discovery row naturally shows the complete word because every position was found by the player.
- The player's accepted guesses remain visible in the existing history grid.

## Logging

No new log events. Existing events are unchanged and must not contain the target, target letters, discovered or revealed positions, or player guesses.

## Validation boundary

Automated tests cover the core discovery rule (`test_discovery`) and the public round contract through full-round flows (`test_discovery_flow`), plus all pre-existing suites as regression. Automated IHM tests are temporarily deferred by the user-approved constitution exception; rendering, read-only behavior, and navigation require the manual scenarios in `quickstart.md` and must be reported as not run when no display is available.
