# Research: Optional Help Reveal

**Date**: 2026-12-29

## Decision: strict distinct-position threshold

Use `2 * distinct_correct_positions < word_length`; do not round the half down.

**Rationale**: the user confirmed that exactly half never triggers. For odd lengths, the first integer above half also does not trigger: length 9 triggers with 0–4 and not with 5.

**Alternatives considered**: rounded-down integer half (rejected); cumulative green cells (rejected because repeated positions would be overcounted).

## Decision: deterministic leftmost eligible position

Select the lowest zero-based position that has never been `CORRECT_POSITION` in an accepted guess.

**Rationale**: the user selected the leftmost position, removing the previous random/deterministic ambiguity.

**Alternatives considered**: random position (rejected); letter-based eligibility (rejected because a duplicate letter green elsewhere must not exclude another position).

## Decision: option snapshot at round construction

The starting-page checkbox is unchecked by default and exists only there. The round captures its value once and ignores later mutable settings changes.

**Rationale**: the user confirmed that the option cannot be changed after launch and that checking it does not immediately reveal a letter.

**Alternatives considered**: reading settings on every guess (rejected); a mid-round checkbox (rejected).

## Decision: dedicated hint row and clarified privacy

Show the revealed letter in a dedicated non-interfering row above the grid, even if the player had not found it. Do not show the complete target during active play. Show it only in the existing end-of-round loss dialog; abandon keeps it hidden. Preserve the player's guess history.

**Rationale**: this implements the user's explicit display answers without confusing UI visibility with log privacy.

**Alternatives considered**: pre-filling/locking input (rejected); hiding the help letter until found (rejected); suppressing all target-derived letters (contradicts the confirmed help display).

## Decision: no CLI; complete removal

Delete the existing CLI executable, its tests and build wiring, and active CLI contracts/scenarios. The game is played only through the IHM. Test-only constructors remain library facilities, not player interfaces.

**Rationale**: the user explicitly confirmed complete removal of the existing CLI, not merely omission of a new CLI for this feature.

**Alternatives considered**: retain CLI for testing (rejected); add a CLI equivalent for the checkbox (rejected).

## Decision: testing and versions

Write deterministic core/settings tests first and observe RED. Do not add automated IHM tests in this iteration; document manual IHM validation. Because CLI removal breaks an existing interface, use application version 1.0.0. Constitution 2.0.0 records the IHM-only principle and temporary IHM-test exception.

**Alternatives considered**: MINOR 0.3.0 (invalid for a breaking removal); claiming automated IHM coverage (not available under the approved exception).
