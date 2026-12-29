# Feature Specification: Quit Game Anytime & Abandon Current Round

**Feature Branch**: `002-quit-abandon-game`

**Created**: 2026-12-29

**Status**: Draft

**Input**: User description: "suite à la première implémentation du jeu, je voudrais apporter quelques améliorations. Il faudrait pouvoir quitter le jeu à n'importe quel moment. Il faudrait pouvoir abandonner la partie en cours."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Quit the game from any screen (Priority: P1)

A player can exit the application at any moment, from whichever screen is displayed: the starting page, the game page while a round is in progress, or the end-of-round dialog. A visible Quit control is offered on each screen, and the standard window close button keeps working everywhere.

**Why this priority**: Leaving the application is basic hygiene. Today the only way out is the window manager's close button; no in-app quit path exists, and nothing in the game flow lets the player exit deliberately from mid-round.

**Independent Test**: Can be fully tested by launching the game, navigating to each screen (starting page, mid-round game page, end-of-round dialog), activating Quit on each, and verifying the application exits every time. Delivers a complete "leave the game" journey on its own.

**Acceptance Scenarios**:

1. **Given** the starting page is displayed, **When** the player activates the Quit control, **Then** the application exits immediately, without confirmation.
2. **Given** a round is in progress on the game page, **When** the player activates the Quit control, **Then** a confirmation dialog is shown; on confirmation, the application exits, and on cancel, the round continues unchanged. (User-confirmed)
3. **Given** the end-of-round dialog is displayed, **When** the player activates the Quit control, **Then** the application exits immediately, without confirmation.
4. **Given** any screen is displayed, **When** the player uses the window close button, **Then** the application exits; mid-round, the same confirmation rule as the Quit control applies. (User-confirmed)

---

### User Story 2 - Abandon the current round (Priority: P2)

A player whose round is in progress can abandon it: the round ends without being counted as a win or a loss, and the player returns to the starting page, where they can change settings or start a new round.

**Why this priority**: Today a player facing a hard word must burn all 8 attempts or kill the application; there is no clean "give up and restart" path. Abandon delivers that path independently of the quit story.

**Independent Test**: Can be fully tested by starting a round, entering one or more guesses, activating Abandon, and verifying the round ends and the starting page appears; then starting a new round and verifying a fresh grid and a new target word.

**Acceptance Scenarios**:

1. **Given** a round is in progress, **When** the player activates the Abandon control, **Then** a confirmation dialog is shown; on confirmation, the round ends and the starting page is displayed, and on cancel, the round continues unchanged. (User-confirmed)
2. **Given** a round has been abandoned, **When** the player starts a new round, **Then** a fresh round begins with an empty grid and a new target word matching the current settings.
3. **Given** a round is in progress, **When** the player abandons it, **Then** the target word is kept hidden: abandoning is not a loss and does not reveal the word. (User-confirmed)
4. **Given** a round has ended (win or loss), **When** the end-of-round dialog is displayed, **Then** no Abandon control is offered (the round is already over).

---

### Edge Cases

- **Quit with zero guesses made**: quitting right after a round starts behaves like quitting mid-round (confirmation required).
- **Abandon with zero guesses made**: allowed; the round ends like any abandon (confirmation required).
- **Abandon on the final attempt**: allowed while the round is still in progress; once the round has ended (win or loss), only the end-of-round dialog actions apply.
- **Window close mid-round**: treated exactly like activating the Quit control (confirmation required).
- **Cancelling a confirmation**: the application stays open and the round continues exactly as before, no attempt consumed, no state changed.
- **Repeated activation**: once the application is exiting or the round has been abandoned, further activations have no effect.
- **Settings after abandon**: after abandoning, language and word length are changeable on the starting page, exactly as after any ended round.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provide a visible Quit control on the starting page.
- **FR-002**: System MUST provide a visible Quit control on the game page, available at any moment while a round is in progress.
- **FR-003**: System MUST provide a visible Quit control on the end-of-round dialog.
- **FR-004**: Activating Quit MUST exit the application, regardless of the displayed screen.
- **FR-005**: The window close button MUST remain a working quit path on every screen, equivalent to the Quit control (including the same confirmation rule mid-round).
- **FR-006**: System MUST provide a visible Abandon control on the game page while a round is in progress.
- **FR-007**: Activating Abandon MUST end the current round; the round MUST be recorded as abandoned, not as a win or a loss.
- **FR-008**: After a round is abandoned, System MUST display the starting page, where settings can be changed and a new round started.
- **FR-009**: The Abandon control MUST NOT be available once a round has ended (win or loss).
- **FR-010**: Quitting while a round is in progress, and abandoning a round, MUST ask for player confirmation before taking effect; cancelling the confirmation MUST leave the application and the round unchanged. Quitting from the starting page or the end-of-round dialog MUST take effect immediately, without confirmation. (User-confirmed)
- **FR-011**: When a round is abandoned, System MUST keep the target word hidden; unlike a loss, abandoning MUST NOT reveal it. (User-confirmed)

### Key Entities *(include if feature involves data)*

- **Round**: One play session; attributes: target word, selected word length, attempts used, attempts remaining, status (in progress / won / lost / abandoned), ordered list of guesses. This feature adds the *abandoned* status: the round ends by player decision, not by a win or by attempt exhaustion.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player can exit the application from any screen in at most 2 deliberate actions (one activation, plus at most one confirmation).
- **SC-002**: 100% of the application's screens (starting page, game page, end-of-round dialog) offer a visible quit path.
- **SC-003**: A player can abandon a round in progress and start a new round in under 30 seconds.
- **SC-004**: In a usability test with at least 5 participants, 100% of participants can find and use both the Quit and Abandon controls without assistance.

## Assumptions

- The game remains a single-player, offline desktop application; quitting mid-round does not persist the round — on next launch the player lands on the starting page (no session restore in this feature).
- Abandoned rounds leave no persistent trace: no statistics or history exist yet, and none are introduced by this feature.
- "Quitter le jeu" means exiting the whole application (not merely leaving the current screen); "abandonner la partie" means ending only the current round and returning to the starting page.
- Quit and abandon controls, and their confirmation dialogs, follow GNOME desktop conventions, consistent with the project's technology constraints.
- Existing behavior is unchanged: the win/loss flow, the end-of-round dialog actions (Play again / Back to start), and the settings rules all keep working as specified in `001-oxymot-game`.
