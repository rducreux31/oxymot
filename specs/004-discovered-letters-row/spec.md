# Feature Specification: Persistent Discovered-Letters Row

**Feature Branch**: `004-discovered-letters-row`

**Created**: 2026-12-29

**Status**: Draft

**Input**: User description: "ajouter une ligne en haut affichant les lettres au fur et à mesure qu'elles sont découvertes. Le joueur ne peut pas écrire dans cette ligne. L'indice s'affiche également dans cette ligne (réutiliser la ligne qui apparaît avec l'indice mais l'afficher tout le temps)"

## User Scenarios & Testing *(mandatory)*

### User Story 1 — See discovered letters accumulate (Priority: P1)

As a player, I want a row at the top of the game screen that shows the letters I have discovered (correctly placed) as the round progresses, so that I can track what I know without re-reading my whole guess history.

**Why this priority**: This is the core value of the feature — persistent, at-a-glance knowledge of found letters.

**Independent Test**: Play a round with deterministic guesses and verify that the top row fills in exactly the green positions after each accepted guess, and stays empty elsewhere.

**Acceptance Scenarios**:

1. **Given** a new round, **when** the game screen opens, **then** the discovery row is visible above the guess grid with all cells empty.
2. **Given** a round in progress, **when** an accepted guess places a letter at the correct position, **then** that letter appears in the discovery row at that position.
3. **Given** a letter already discovered at a position, **when** later guesses are submitted, **then** the letter remains displayed and is never removed or changed.
4. **Given** a position never found correct, **when** guesses are submitted, **then** that position's cell stays empty in the discovery row.
5. **Given** a guess is rejected (wrong length, not in dictionary, invalid characters), **when** the rejection is displayed, **then** the discovery row is unchanged.

---

### User Story 2 — Hint letter shares the same always-visible row (Priority: P1)

As a player who enabled help, I want the help-revealed letter to appear in the same top row as my discovered letters, so that all known letters are gathered in one place and no separate hint row pops into existence mid-round.

**Why this priority**: The user explicitly requested reusing the existing hint line and showing it at all times; merging both information sources in one row is half of the feature request.

**Independent Test**: Start a round with help enabled and verify the row is visible from the start (empty), then trigger help and verify the hint letter appears in that same row at its position.

**Acceptance Scenarios**:

1. **Given** a round with any help setting, **when** the game screen opens, **then** the row is visible even though no letter has been discovered yet.
2. **Given** help has been revealed at a position, **when** the row is displayed, **then** the help letter appears at its position in the same row as player-discovered letters.
3. **Given** a round in progress, **when** help triggers, **then** no additional or separate hint row appears anywhere on the screen.
4. **Given** a position discovered by the player and the help letter at another position, **when** both are shown, **then** both letters are visible simultaneously in the same row.

---

### User Story 3 — The row is read-only (Priority: P2)

As a player, I want the discovery row to be display-only, so that my keyboard input always goes to the current guess row and I can never accidentally type into or erase the discovered letters.

**Why this priority**: Explicitly requested by the user; it is a constraint on the row rather than new gameplay value, and the row is inherently non-editable today.

**Independent Test**: With the row visible and partially filled, type letters, press Backspace and Enter, and verify the row content never changes and input only affects the current guess row.

**Acceptance Scenarios**:

1. **Given** the game screen with the discovery row visible, **when** the player types letters, **then** the letters appear only in the current guess row, never in the discovery row.
2. **Given** a partially filled discovery row, **when** the player presses Backspace or Enter, **then** the discovery row content is unaffected.
3. **Given** the discovery row, **when** the player attempts to focus or click into it, **then** it does not accept text input or selection for editing.

---

### Edge Cases

- A position found correct in several guesses always shows the same letter (a green evaluation means the letter equals the target letter at that position), so the row never faces conflicting letters for one cell.
- Discovering one occurrence of a duplicated letter does not reveal other occurrences at different positions; each position is discovered independently.
- The help feature never selects an already-green position (spec 003), so the help letter and a player-discovered letter never compete for the same cell; if they did, both would show the identical target letter.
- On a winning guess, every position is correct, so the row shows the complete word — acceptable because the player found every letter themselves.
- On a loss, the row still shows only the positions the player discovered; the complete target reveal remains handled by the existing end-of-round display.
- On abandon, the row keeps its current content and the target stays hidden.
- Word lengths 7–10: the row always has exactly as many cells as the grid has columns, aligned with them.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game screen MUST display a discovery row of exactly N cells (N = word length) positioned directly above the guess grid, each cell aligned with its grid column.
- **FR-002**: The discovery row MUST be visible at all times while the game screen is shown, including at round start before any letter is discovered (all cells empty). It MUST NOT be hidden until some condition is met.
- **FR-003**: A position MUST be displayed as discovered when at least one accepted guess evaluated that position as correct (green), or when the help feature has revealed that position. Orange (wrong position) and red (absent) evaluations MUST NOT mark a position as discovered.
- **FR-004**: The letter displayed at a discovered position MUST be the target letter at that position (identical to the green guessed letter).
- **FR-005**: Once displayed, a discovered letter MUST remain displayed, unchanged, until the end of the round. Later guesses MUST NOT remove, move, or replace it.
- **FR-006**: Rejected guesses MUST NOT modify the discovery row in any way.
- **FR-007**: The help-revealed letter MUST appear in the discovery row at its position, alongside player-discovered letters. No separate or additional hint row MAY be displayed.
- **FR-008**: The discovery row MUST NOT accept keyboard input, text entry, or editing of any kind. Player input MUST go exclusively to the current guess row of the main grid.
- **FR-009**: Displaying or updating the discovery row MUST NOT submit guesses, consume attempts, or trigger win/loss/help transitions by itself.
- **FR-010**: The discovery row MUST NOT reveal the complete target word during an active round; only discovered positions are shown. End-of-round reveal rules (full target after a loss, hidden after abandon) remain unchanged.
- **FR-011**: The discovery rule (which positions count as discovered) MUST be computed by the game core library, independently of the graphical interface, so it can be verified by automated tests.
- **FR-012**: Any logging associated with this feature MUST NOT contain the target word, its letters, discovered or revealed positions, or the player's guesses.
- **FR-013**: The product MUST NOT expose a CLI game mode; play is exclusively through the graphical interface.

### Key Entities *(include if feature involves data)*

- **Round**: exposes accepted guesses with per-position evaluations and the help position; the discovered-position set derives from the union of green positions across accepted guesses plus the help position. No new stored state is required.
- **Discovery row (UI)**: a read-only row of N cells mirroring the grid columns; presents discovered letters and the help letter; never a player input area.
- **Guess / LetterState**: unchanged; "green" denotes a `CORRECT_POSITION` evaluation and is the only evaluation that marks a position as discovered.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In automated core tests, 100% of accepted guesses update the discovered-position set exactly per the union rule (distinct green positions plus the help position), across word lengths 7–10.
- **SC-002**: In automated tests, 100% of rejected guesses leave the discovered-position set unchanged.
- **SC-003**: In automated tests, 100% of discovered letters remain present and unchanged after all subsequent accepted guesses until round end.
- **SC-004**: Manual IHM validation confirms the row is visible from round start with empty cells, fills in after each accepted guess, and never accepts keyboard input or focus for editing.
- **SC-005**: Manual IHM validation confirms the help letter appears in the same row as player-discovered letters and that no separate hint row is displayed.

## Assumptions

- The existing hint row from feature 003 (directly above the guess grid, below the attempts indicator) is reused and becomes the discovery row; "en haut" means above the guess grid at that existing location.
- "Discovered" letters means correctly placed (green) letters only; orange letters (present but misplaced) are not shown in the row because the row is positional.
- Discovered letters and the help letter use the same visual style; no distinct styling distinguishes help from player-found letters.
- On a win, the row shows the complete word because every position was found by the player; this is accepted behavior.
- After a loss, the row continues to show only discovered positions; the full target reveal stays in the existing end-of-round display.
- The discovery computation lives in the core library with automated tests (constitutional principle I and III); IHM rendering receives documented manual validation while the temporary IHM-testing exception is active.
- There is no CLI game mode or CLI output contract.
