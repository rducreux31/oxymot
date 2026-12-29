# Feature Specification: Per-Attempt Timer

**Feature Branch**: `005-attempt-timer`

**Created**: 2026-12-29

**Status**: Draft

**Input**: User description: "pendant la partie, le joueur à une minute par tentative. Si le temps est écoulé, le joueur perd une tentative et le curseur se déplace à la ligne suivante. Le joueur ne peut plus remplir la ligne correspondate à la tentative perdue."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Play each attempt under a one-minute time limit (Priority: P1)

As a player, during a round I have one minute per attempt to type and validate my guess, so that each try is time-boxed like in the TV game show. The minute starts when my attempt becomes active (at round start, or when the cursor moves to a new line) and I can see how much time remains.

**Why this priority**: This is the core of the request — the one-minute-per-attempt rule changes how every round is played.

**Independent Test**: Start a round and verify that each new attempt gets a fresh 60-second budget, that the remaining time is visible, and that validating a guess before the limit moves the cursor to a new line with a reset timer.

**Acceptance Scenarios**:

1. **Given** a new round starts, **When** the first line becomes active, **Then** a 60-second time budget starts for that attempt and the remaining time is displayed.
2. **Given** an attempt is active with time remaining, **When** the player validates an accepted guess, **Then** the cursor moves to the next line and a fresh 60-second budget starts there.
3. **Given** an attempt is active, **When** the player watches the screen, **Then** the displayed remaining time decreases and is visible at all times.
4. **Given** an attempt is active, **When** the player submits a rejected guess (wrong length or not in the dictionary), **Then** the same attempt continues with its original time budget (no reset, no extra time).

---

### User Story 2 — Lose the attempt and lock the line on timeout (Priority: P1)

As a player, when my minute elapses before I validate a guess, I lose that attempt: the cursor moves to the next line and the expired line can never be filled in or modified again.

**Why this priority**: This is the explicit consequence rule requested by the user; without it the timer has no effect on gameplay.

**Independent Test**: Let the timer expire on an active line and verify that one attempt is consumed, the cursor advances, and the expired line rejects any further input or editing.

**Acceptance Scenarios**:

1. **Given** an attempt is active and its 60 seconds elapse with no validated guess, **When** the time is up, **Then** the attempt is consumed as lost and the cursor moves to the next line with a fresh 60-second budget.
2. **Given** a line has expired, **When** the player types, presses Backspace, or tries to validate, **Then** the expired line's content cannot be changed and no guess can be submitted from it.
3. **Given** a line has expired, **When** it is displayed, **Then** it is visually marked as expired so the player can distinguish it from active, completed, and pending lines.
4. **Given** the player had partially typed a word when time expired, **When** the line locks, **Then** the partial entry remains visible but frozen on the expired line.

---

### User Story 3 — Timeout on the last attempt ends the round (Priority: P2)

As a player, if my last remaining attempt expires, the round ends in a loss and the target word is revealed, exactly as if I had spent my last attempt on a wrong guess.

**Why this priority**: Required for consistency of the loss condition, but it is a direct consequence of stories 1–2 rather than new gameplay.

**Independent Test**: Play until one attempt remains, let the timer expire, and verify the round ends in a loss with the target word revealed.

**Acceptance Scenarios**:

1. **Given** exactly one attempt remains and its time elapses, **When** the timeout occurs, **Then** the round ends in a loss and the complete target word is revealed.
2. **Given** a round ends by win, loss, or abandon while a timer is running, **When** the round is over, **Then** no timer keeps running and no further attempt can be consumed.

---

### Edge Cases

- **Partial input at timeout**: letters already typed stay visible on the expired line but are frozen (read-only); they are not submitted, not scored, and not treated as a guess. (Assumption — see Assumptions.)
- **Timeout on the final attempt**: the round ends in a loss and the target word is revealed, same as ordinary attempt exhaustion.
- **Rejected guess near the deadline**: a rejected guess (wrong length, not in dictionary) does not stop or reset the timer; if time expires while the rejection message is shown, the timeout applies normally.
- **Round ends while timer runs** (win, loss, or abandon per spec 002): the timer stops immediately and has no further effect.
- **Interaction with help reveal (spec 003)**: a timeout consumes an attempt and counts toward the help trigger. Help MUST still activate whenever only 3 attempts remain — whether the consumed attempts were accepted guesses or timeouts — provided the other help conditions are met (help enabled, round in progress, fewer than half of the distinct positions green, no earlier help). (User-confirmed)
- **Timer start moment**: the budget starts when the attempt becomes active (round start or cursor move), not on the first keystroke.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: During a round, each attempt MUST have a time limit of 60 seconds.
- **FR-002**: The time budget of an attempt MUST start when that attempt becomes active: at round start for the first line, and when the cursor moves to a new line after an accepted guess or a timeout.
- **FR-003**: System MUST display the remaining time of the current attempt to the player at all times while the attempt is active.
- **FR-004**: When the time limit expires before a guess is validated, System MUST consume the attempt as lost.
- **FR-005**: On timeout, System MUST move the cursor to the next line and start a fresh time budget there.
- **FR-006**: A timed-out line MUST become permanently uneditable: the player MUST NOT be able to add, remove, or modify letters on it, nor submit a guess from it.
- **FR-007**: A timed-out line MUST be visually marked as expired, distinguishable from active, completed, and pending lines.
- **FR-008**: Partial input present on the line at timeout MUST remain displayed but frozen on the expired line.
- **FR-009**: If the timed-out attempt was the last remaining attempt, System MUST end the round in a loss and reveal the complete target word.
- **FR-010**: Rejected guesses (wrong length, not in dictionary, invalid characters) MUST NOT reset, stop, or extend the current attempt's time budget.
- **FR-011**: The timer MUST stop when the round ends (win, loss, or abandon) and MUST NOT run outside an active round.
- **FR-012**: A timeout MUST count as a consumed attempt for the help reveal trigger of spec 003: help MUST be evaluated whenever only 3 attempts remain, regardless of whether the consumed attempts were accepted guesses or timeouts, provided the other help conditions are met.

### Key Entities *(include if feature involves data)*

- **Attempt**: One row of the guess grid; attributes: state (pending / active / completed / expired), time budget (60 seconds), remaining time, current content (partial or validated word). (Conceptual model — remaining time and unsubmitted content live in the UI layer, not in the core `Round` library, per plan.md.)
- **Round**: One play session; extended attributes: per-attempt states and timers, in addition to existing attributes (target word, attempts used/remaining, status, guess history).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Every attempt is time-boxed to exactly 60 seconds: in 100% of cases, an attempt with no validated guess when the limit is reached is consumed as lost.
- **SC-002**: After a timeout, 0 further edits or submissions are possible on the expired line (verifiable by attempting typing, Backspace, and validation on that line).
- **SC-003**: At any moment during an active attempt, the player can read the remaining time for that attempt on the screen.
- **SC-004**: A timeout on the last remaining attempt produces exactly the same round-end outcome (loss + word revealed) as spending the last attempt on a wrong guess, in 100% of cases.

## Assumptions

- The one-minute limit applies per attempt and resets fully at each new attempt (round start, accepted guess, or timeout).
- The remaining time is visible to the player as a countdown, matching the TV game show format; the exact display form (numeric, gauge, etc.) is left to design.
- Partially typed letters at timeout remain visible but frozen on the expired line, consistent with the project principle that the player's guess history may remain displayed.
- Rejected guesses do not reset or pause the timer; only an accepted guess or a timeout ends the current attempt.
- The timer starts when the attempt becomes active, not on the first keystroke, and runs only during an active round.
