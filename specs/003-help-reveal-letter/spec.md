# Feature Specification: Optional Help Reveal

**Feature Branch**: `003-help-reveal-letter`
**Created**: 2026-12-29
**Status**: Implemented; headless tests green (12/12 suites). Manual IHM and packaging validation pending (tasks.md T072). **Amended 2026-12-29**: help trigger now based on attempts remaining (timeouts included, see spec 005); implementation and tests MUST be revisited.
**Input**: When three attempts remain, if the player has found fewer than half of the distinct green positions, the game reveals one letter at its correct position.

## User Scenarios & Testing

### User Story 1 — Enable help before starting (Priority: P1)

As a player, I can opt in to automatic help on the starting page so that the game can help me when I am struggling.

**Independent Test**: Start with the option unchecked and verify that no help is revealed; start with it checked and verify that help can appear when only three attempts remain.

**Acceptance Scenarios**:

1. **Given** the starting page, **when** it is opened with default settings, **then** the help option is unchecked.
2. **Given** the help option is checked, **when** the player starts a round, **then** that round captures the enabled option.
3. **Given** a round has started, **when** the player is playing, **then** the help option cannot be changed in that round.
4. **Given** the option is checked, **when** the player starts a round, **then** no letter is revealed immediately.

### User Story 2 — Receive one deterministic hint (Priority: P1)

As a player who enabled help, I want the game to reveal one green letter when only three attempts remain and I have found strictly fewer than half of the positions, so that I can recover without being given the whole word.

**Independent Test**: Submit deterministic guesses against known targets and verify the trigger boundary, the counted positions, the selected position, and the displayed letter.

**Acceptance Scenarios**:

1. **Given** help is enabled, a round is in progress, exactly five attempts have been consumed (by accepted guesses or timeouts, per spec 005) leaving three remaining, and `2 * correctly_placed_count() < word_length`, **when** the fifth attempt is consumed, **then** exactly one letter is revealed.
2. **Given** help is enabled and the same conditions, **when** the number of distinct green positions is at least half the word length, **then** no letter is revealed.
3. **Given** several guesses made the same position green, **when** counting green positions, **then** that position is counted only once.
4. **Given** help is due, **when** choosing a position, **then** the leftmost position that has never been green in an accepted guess is selected; another occurrence of the same letter does not make that position ineligible.
5. **Given** help has already been revealed, **when** later guesses are submitted, **then** no additional letter or position is revealed and the existing hint remains unchanged.
6. **Given** the guess that consumes the fifth attempt wins the round, **when** it is scored, **then** the round is won and no help is revealed.
7. **Given** help is enabled and the fifth consumed attempt is a timeout (spec 005) with `2 * correctly_placed_count() < word_length`, **when** the timeout occurs, **then** exactly one letter is revealed.

### User Story 3 — Preserve target privacy and history (Priority: P2)

As a player, I want only the promised help letter to be exposed during the round, while my own guesses remain visible and the complete target appears only after a loss.

**Independent Test**: Inspect the round display at each transition and verify that a hint shows one letter, a loss shows the complete target, and abandon never reveals it.

**Acceptance Scenarios**:

1. **Given** a round is active, **when** help is revealed, **then** the help letter is displayed at its position even if the player had not found it.
2. **Given** a round is active, **when** no terminal loss transition has occurred, **then** the complete target word is not displayed by the help feature.
3. **Given** the player submits guesses, **when** they are accepted, **then** the player's own moves remain visible in the game history, including a winning guess equal to the target.
4. **Given** the round is lost, **when** the end-of-round display appears, **then** the complete target word may be revealed.
5. **Given** the round is abandoned, **when** the end-of-round display appears, **then** the complete target word remains hidden.

## Functional Requirements

- **FR-001**: The starting page MUST provide a help checkbox, unchecked by default. It MUST NOT appear as a mid-round setting.
- **FR-002**: The selected value MUST be captured when a round is constructed and MUST remain unchanged for that round, even if mutable application settings change later.
- **FR-003**: No help MUST be revealed for a round that captured the option as disabled.
- **FR-004**: Help MUST be evaluated only after an accepted guess has been scored, or after a timeout has consumed an attempt (spec 005), and after win/loss transitions have been applied.
- **FR-005**: Help MUST trigger only when all conditions hold: help captured enabled; round still in progress; exactly 3 attempts remaining (`MAX_ATTEMPTS - 3` attempts consumed — 5 of 8 — whether by accepted guesses or by timeouts per spec 005); no earlier help; and `2 * correctly_placed_count() < word_length`.
- **FR-006**: The count MUST use distinct zero-based positions that are `CORRECT_POSITION` in at least one accepted guess. Orange/red evaluations and repeated green results at the same position MUST NOT increase the count.
- **FR-007**: The threshold is strict. For lengths 7/8, 0–3 positions trigger and 4 does not; for length 9, 0–4 trigger and 5 does not; for length 10, 0–4 trigger and 5 does not. No rounded-down half is used.
- **FR-008**: On a trigger, the system MUST reveal exactly one letter at the leftmost position that is not green in any accepted guess. Eligibility is position-based, not letter-based.
- **FR-009**: The revealed letter MUST be displayed to the player in a dedicated, non-interfering hint area, including when the player had not found it. It MUST NOT by itself constitute a win or automatically submit a guess.
- **FR-010**: Help MUST occur at most once per round. Later guesses MUST leave the revealed position unchanged. Once revealed, that position is included once in subsequent distinct-position calculations, unioned with green guess positions.
- **FR-011**: The complete target word MUST NOT be revealed during an active round by this feature. It MAY be revealed only in the end-of-round display after a loss; abandon keeps it hidden. Player guess history remains visible.
- **FR-012**: Rejected guesses MUST consume no attempt and MUST NOT trigger help.
- **FR-013**: Help logging MUST contain only non-sensitive metadata (attempt count and word length), never the target, target letters, revealed letter/position, or player guesses.
- **FR-014**: The product MUST NOT expose a CLI game mode; play is exclusively through the graphical interface.

## Success Criteria

- **SC-001**: In automated deterministic core tests, 100% of enabled rounds satisfying all trigger conditions reveal exactly one letter when the fifth attempt is consumed, leaving three attempts remaining.
- **SC-002**: In automated tests, 100% of disabled rounds, rounds with only four attempts consumed, exact-half-or-above rounds, and fifth-attempt wins reveal no help letter.
- **SC-003**: For every tested boundary length (7, 8, 9, 10), the observed trigger matches the strict inequality and distinct-position rule in 100% of cases.
- **SC-004**: After a reveal, 100% of subsequent guesses leave the revealed position unchanged and reveal zero additional help letters.
- **SC-005**: The option is unchecked by default, captured at round start, and not mutable through the round interface in 100% of tested cases.
- **SC-006**: Manual IHM validation confirms that the checkbox is available only on the starting page and that the hint area shows only the revealed letter without preventing normal input.

## Key Entities

- **Round**: captures `help_enabled` at construction; stores one `help_position` (`-1` means none); retains accepted guesses, status, attempts, and target.
- **Settings**: stores the player's help preference with default `false`; the round receives a value snapshot rather than reading mutable settings per guess.
- **Guess / LetterState**: unchanged; accepted guesses supply the green positions used by the distinct-position count.
- **Terminology**: "green" denotes a `CORRECT_POSITION` evaluation; the distinct-position count is `correctly_placed_count()` as defined in data-model.md.

## Assumptions

- The existing eight-attempt limit remains unchanged; three attempts remaining means five attempts consumed, whether by accepted guesses or by timeouts (spec 005, user-confirmed 2026-12-29).
- The help preference uses the same persistent settings mechanism as language and word length, with default `false`.
- The hint is a dedicated row directly above the existing guess grid; it is hidden until needed and does not pre-fill or lock the player's input row.
- Deterministic target injection is a test-only library facility, not a player interface.
- Automated IHM tests are temporarily deferred by explicit user decision on 2026-12-29; automated core/settings tests and manual IHM validation remain required.
- There is no CLI game mode or CLI output contract.

## Edge Cases

- Exactly half the positions green never triggers help; for odd lengths, the first integer above half also does not trigger.
- A position green in several guesses counts once; cumulative green-cell counting is forbidden.
- A duplicate letter already green elsewhere does not make another position ineligible.
- A rejected guess does not consume an attempt and does not advance the trigger.
- A timeout that consumes the fifth attempt (spec 005) triggers help evaluation at that moment if all other conditions hold.
- A winning guess that consumes the fifth attempt transitions to won before help evaluation and therefore reveals nothing.
- The attempts-consumed equality can occur only once, so post-reveal tests verify persistence rather than attempting to satisfy the trigger again.
- A later guess that greens the already revealed position does not double-count it.
- A loss after help reveals the complete target only in the end-of-round display; abandon does not.
