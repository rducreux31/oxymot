# IHM Contract: Optional Help

There is intentionally **no CLI contract**. The graphical interface is the only player interface.

## Starting page

- Display one help checkbox in addition to the existing language, length, Play, and Quit controls.
- Initialize it from the persisted help preference; default is unchecked.
- Toggling it updates the preference but does not start a round or reveal a letter.
- Do not render this setting on the game page or end-of-round dialog.

## Round launch

- Pass the current preference value into the new round once.
- The round exposes the captured value read-only and never rereads mutable settings during guessing.
- “Play again” creates a new round; without returning to the starting page, the preference has not changed.

## Game page

- Create a dedicated hint row immediately above the existing grid, initially hidden.
- While `help_position == -1`, keep it hidden.
- Once `help_position >= 0`, show it and place only the target letter at that zero-based position, using the existing correct-position visual style. Every other hint cell stays empty.
- Keep the revealed letter visible for the rest of the round. Later guesses must not move, duplicate, or replace it.
- Do not pre-fill or lock the input row; normal submission, validation, scoring, and history remain unchanged.
- Do not display the complete target word during active play.

## End of round

- Preserve existing behavior: a lost round may reveal the complete target in `EndRoundDialog`; an abandoned round keeps it hidden.
- The player's accepted guesses remain visible in the existing history, including a winning guess equal to the target.

## Logging

A help event contains only `ATTEMPTS_USED` and `WORD_LENGTH`. It must not contain the target, target letters, revealed letter/position, or player guesses.

## Validation boundary

Automated tests cover core rules and settings/integration behavior. Automated IHM tests are temporarily deferred by the user-approved constitution exception; rendering and navigation require the manual scenarios in `quickstart.md` and must be reported as not run when no display is available.
