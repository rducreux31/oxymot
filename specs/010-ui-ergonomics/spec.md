# Feature Specification: Game UI Ergonomics

**Feature Branch**: `010-ui-ergonomics`

**Created**: 2026-12-30

**Status**: Draft

**Input**: User description: "je voudrait améliorer l'ergonomie de l'interface. Sur la page de jeu, je voudrais mettre la définition entre la zone où les lettres découvertes s'affichent et la zone de jeu." then "améliore aussi l'ergonomie générale en te basant sur les bonnes pratiques" — scope confirmed by the user: definition placement + FR/EN UI translation + keyboard/visual feedback + accessibility.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Read the definition between discovered letters and the game grid (Priority: P1)

As a player, I want the target word's definition displayed on the game page between the discovered-letters row (above) and the guess grid (below), so that the clue sits visually adjacent to both the letters I have already found and the grid where I type my guesses, making the deduction flow more natural.

**Why this priority**: This is the originally requested change — a single, explicit layout improvement. It is independently deliverable.

**Independent Test**: Open the game page during a round and verify the vertical order of zones is: attempts/countdown indicator, discovered-letters row, definition, guess grid. Delivers the requested ergonomic improvement on its own.

**Acceptance Scenarios**:

1. **Given** a round in progress, **When** the game page is displayed, **Then** the definition appears below the discovered-letters row and above the guess grid.
2. **Given** a round in progress, **When** the player reads the page top to bottom, **Then** the vertical order is: attempts/countdown indicator, discovered-letters row, definition, guess grid, message area, buttons.
3. **Given** a definition displayed in its new position, **When** the player submits guesses that discover letters, **Then** the definition remains visible in the same position and is not displaced by the discovery row updating.

---

### User Story 2 - Play with the interface in my language (Priority: P1)

As a French-speaking (resp. English-speaking) player, I want all interface texts — buttons, indicators, messages, dialogs, and the starting page options — displayed in the language I selected for the game, so that I never have to read game UI in a foreign language while playing word games in my own.

**Why this priority**: The game content is already bilingual (FR/EN dictionaries) but every UI string is currently hardcoded in English ("Attempt X/8", "Time left", "Abandon", "Quit", "Language:", etc.). This is the most visible ergonomic inconsistency for French players and a standard expectation for desktop applications.

**Independent Test**: Start the application, select French on the starting page, play a full round (including rejections, timeout, help, abandon confirmation, and end-of-round dialog), and verify every player-facing string is in French; repeat with English selected.

**Acceptance Scenarios**:

1. **Given** the starting page, **When** the player selects French, **Then** all starting page labels and buttons are displayed in French.
2. **Given** a round started in French, **When** the game page is displayed, **Then** the attempts indicator, countdown, message area, and buttons are in French.
3. **Given** a round in French, **When** a guess is rejected (wrong length, not in dictionary, invalid characters) or an attempt times out, **Then** the displayed message is in French.
4. **Given** a round in French, **When** a confirmation or end-of-round dialog appears, **Then** the dialog texts and buttons are in French.
5. **Given** the player selects English, **When** any page or dialog is displayed, **Then** all player-facing strings are in English (current behavior preserved).
6. **Given** a string with a variable part (e.g., attempt number, remaining seconds), **When** displayed in either language, **Then** the variable part is correctly inserted and the sentence is grammatically correct in that language.

---

### User Story 3 - Get clear keyboard and visual feedback (Priority: P2)

As a player, I want destructive actions clearly marked, keyboard focus visible, and common keyboard shortcuts to work, so that I can play efficiently and never trigger an irreversible action (abandon, quit) by mistake.

**Why this priority**: Standard desktop ergonomics (GNOME HIG): destructive actions must be visually distinct, focus must be visible, and primary actions should be reachable via Enter. These are refinements on top of the P1 stories.

**Independent Test**: Navigate the whole application with keyboard only and verify focus visibility, Enter-to-play, and destructive styling of Abandon/Quit.

**Acceptance Scenarios**:

1. **Given** a round in progress, **When** the game page is displayed, **Then** the Abandon button is visually styled as a destructive action (distinct from the neutral Quit button).
2. **Given** the starting page, **When** the player presses Enter (with default focus), **Then** a new round starts with the current settings (Play is the default action).
3. **Given** any page, **When** the player navigates with Tab, **Then** the focused control is visibly highlighted and the focus order follows the visual reading order.
4. **Given** a confirmation dialog for abandon/quit, **When** it opens, **Then** the safe action (cancel/keep playing) is the default focused button, not the destructive one.

---

### User Story 4 - Use the application with assistive technology (Priority: P2)

As a player using a screen reader or keyboard-only navigation, I want every control and game cell to expose an accessible name and role, so that I can understand and play the game without sighted assistance.

**Why this priority**: Accessibility is a baseline quality bar for GNOME applications; the guess grid and discovery row are currently plain labels with no accessible description, making the core game opaque to screen readers.

**Independent Test**: With a screen reader (or the GTK inspector accessibility view), traverse the starting page, game page, and dialogs and verify every interactive control and every game cell announces a meaningful name/state.

**Acceptance Scenarios**:

1. **Given** the starting page, **When** a screen reader focuses each option (language, word length, difficulty, help), **Then** it announces the option label and current value.
2. **Given** the game page, **When** a screen reader focuses a guess grid cell, **Then** it announces the cell position (row/column) and its content/state (empty, current input, correct, wrong position, absent, expired).
3. **Given** the game page, **When** a screen reader focuses the discovery row, **Then** it announces discovered letters and their positions.
4. **Given** any dialog, **When** it opens, **Then** its title and message are announced and its buttons have accessible names.

---

### Edge Cases

- What happens on narrow windows or with long definitions? The definition must wrap within its allotted width and never push the guess grid off-screen or overlap adjacent zones; existing wrapping behavior is preserved.
- What happens when the discovery row is empty (round start)? The definition still sits directly below the (empty) discovery row and above the grid — the zone order is stable regardless of row content.
- What happens when switching language on the starting page after a round? The starting page texts update immediately to the newly selected language; in-round language never changes mid-round (a round keeps the language it started with).
- Are there strings with plural or gender agreement in French (e.g., "1 tentative restante" vs "2 tentatives restantes")? Translations MUST handle plural forms correctly rather than naive concatenation.
- What happens in both languages and all difficulty modes (feature 008)? The layout order and accessibility behavior are identical; only texts change with language.
- Does translation affect logged output? No — structured logs keep their existing format and must never contain the target word or its letters (constitution principle V); only player-facing strings are translated.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game page MUST display the target word's definition between the discovered-letters row and the guess grid (definition below the discovery row, above the grid).
- **FR-002**: The relative vertical order of all other game page zones MUST remain unchanged: attempts/countdown indicator first, then discovered-letters row, then definition, then guess grid, then message area, then button row.
- **FR-003**: The definition's content, visibility duration during the round, and round-end behavior MUST be identical to current behavior; only its position changes.
- **FR-004**: Every player-facing string in the application (starting page, game page, message area, confirmation dialogs, end-of-round dialog, button labels) MUST be available in both French and English.
- **FR-005**: The interface language MUST follow the game language selected on the starting page; switching the selection updates starting page texts immediately, and a round in progress keeps the language it started with.
- **FR-006**: Translations MUST handle variable insertions (attempt numbers, countdown seconds, word length) and French plural/agreement forms correctly.
- **FR-007**: The Abandon button MUST be visually styled as a destructive action, distinct from neutral buttons; destructive confirmation dialogs MUST default focus to the safe (cancel) action.
- **FR-008**: The starting page MUST start a round when the player presses Enter (Play as default action), and keyboard focus MUST be visible with a logical focus order on every page.
- **FR-009**: Every interactive control MUST expose an accessible name; guess grid cells and discovery row cells MUST expose their position and state (empty, filled, correct, wrong position, absent, expired, discovered) to assistive technology.
- **FR-010**: No game rule, scoring, timer, dictionary, or input-validation behavior MUST change as a result of this feature; structured logging content and format MUST remain unchanged.

### Key Entities

- **Game page layout**: the vertical arrangement of zones on the game screen (attempts/countdown indicator, discovered-letters row, definition, guess grid, message area, button row). This feature changes only the position of the definition zone within that arrangement.
- **UI string catalog**: the set of player-facing strings, each with a French and an English variant, keyed by meaning rather than by concatenated fragments, so translations can handle word order and plurals.
- **Accessible game cell**: a grid or discovery cell exposing position (row/column) and state to assistive technology, in addition to its visual content.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of game page zones appear in the specified vertical order (attempts/countdown, discovery row, definition, guess grid, message area, buttons) in manual validation across both languages and all difficulty modes.
- **SC-002**: 100% of player-facing strings are displayed in the selected language during a full manual pass (starting page, round with rejections/timeout/help, abandon confirmation, win dialog, loss dialog) in both French and English; zero untranslated string remains.
- **SC-003**: Manual keyboard-only validation confirms: Enter starts a round from the starting page, focus is always visible, focus order matches reading order, and abandon/quit confirmations default to the safe action.
- **SC-004**: Manual accessibility validation (screen reader or GTK accessibility inspection) confirms every control and every game cell announces a meaningful name and state (per contracts/ui-accessibility.md §D), in both languages.
- **SC-005**: Zero changes to game logic behavior: all existing automated tests for game logic, settings, and library contracts still pass. The only permitted test modification is updating assertions that referenced the removed `RejectReason.to_message()` literal strings (tasks.md T017) to assert on the enum instead — no behavioral assertion changes.

## Assumptions

- The interface language follows the game language selected on the starting page (no separate UI-language setting); this matches the game's bilingual FR/EN scope and avoids adding a new setting.
- French and English translations are provided for all player-facing strings; no other languages are in scope.
- The current definition display behavior (features 008/009: shown throughout the round, real curated definition) is correct and only its position is in scope.
- The attempts/countdown indicator stays above the discovered-letters row; only the definition moves.
- Styling of the definition (centered, wrapped, max width) is preserved as-is; only placement changes.
- Adwaita widget refactoring (HeaderBar, PreferencesGroup, StatusPage) was considered and explicitly excluded from this feature's scope by the user; existing Gtk container structure is kept.
- Manual IHM validation (per the active constitution exception on automated IHM tests) is the acceptance method for layout, translation, keyboard, and accessibility changes; automated tests cover the unchanged game logic and any new non-IHM components (e.g., string catalog lookup, if implemented as a library).
- The end-of-round dialog content stays as-is except for translation; no redesign of dialogs is in scope.
