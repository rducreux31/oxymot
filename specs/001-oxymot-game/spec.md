# Feature Specification: Multilingual Oxymot Game

**Feature Branch**: `001-oxymot-game`

**Created**: 2026-12-29

**Status**: Draft

**Input**: User description: "créer un jeu oxymot multilingue (langue de l'OS par défaut mais avec possibilité de changer la langue dans le menu \"paramètres\". Le joueur sélectionne le nombre de lettres que va comporter le mot à deviner (entre 7 et 10 lettres). Le jeu s'affiche sous forme d'une grille simple. Le joueur doit saisir un mot au clavier puis valider. Les lettres présentes dans le mot s'affichent en vert. Les lettres présentes dans le mot mais à la mauvaise place en orange. Les lettres non présentes dans le mot, en rouge. Le joueur a un nombre de tentatives limité pour trouver le mot."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play a complete game round (Priority: P1)

A player launches the game, chooses a word length (7–10 letters), and plays a full round: they type candidate words, validate each one, and see color-coded feedback after each guess (green = correct letter, correct position; orange = correct letter, wrong position; red = letter not in the word). The round ends when the player finds the word or exhausts their limited attempts.

**Why this priority**: This is the core game loop. Without it, there is no product. Every other story depends on this one.

**Independent Test**: Can be fully tested by launching the game, selecting a word length, entering guesses until win or loss, and verifying color feedback and end-of-round behavior. Delivers a playable game.

**Acceptance Scenarios**:

1. **Given** the game is launched, **When** the player selects a word length between 7 and 10, **Then** a new round starts with an empty grid sized to that word length.
2. **Given** a round is in progress, **When** the player types a word of the correct length and validates, **Then** each letter is displayed with color feedback: green (correct letter, correct position), orange (correct letter, wrong position), red (letter absent from the target word).
3. **Given** a round is in progress, **When** the player guesses the target word, **Then** the game declares a win and ends the round.
4. **Given** a round is in progress, **When** the player uses their last allowed attempt (8th) without finding the word, **Then** the game declares a loss, reveals the target word, and ends the round.
5. **Given** a round is in progress, **When** the player submits a word that is not in the active language's dictionary, **Then** the guess is rejected with a message, the grid is unchanged, and no attempt is consumed.
6. **Given** a round is in progress, **When** the player submits a word whose length differs from the selected word length, **Then** the guess is rejected with a message and no attempt is consumed.

---

### User Story 2 - Configure language and word length via settings (Priority: P2)

A player opens the settings menu from the starting page to change the game language (defaulting to the operating system language on first launch, falling back to English when the OS language is unsupported) and to select the word length for the next round. The language cannot be changed while a round is in progress.

**Why this priority**: Multilingual support and configurable word length are explicitly requested differentiators, but the game is playable with defaults alone. This story delivers the "multilingual" and "7–10 letters" promises.

**Independent Test**: Can be tested by opening settings, changing the language, starting a new round, and verifying the target word and UI are in the selected language and the grid matches the chosen length.

**Acceptance Scenarios**:

1. **Given** the game is launched for the first time, **When** the player has not changed any setting, **Then** the game language matches the operating system language (or English when the OS language is neither French nor English).
2. **Given** the settings menu is open, **When** the player selects a different language, **Then** subsequent rounds use that language for the target word and the interface reflects the change.
3. **Given** the settings menu is open, **When** the player selects a word length between 7 and 10, **Then** the next round uses a target word of exactly that length.
4. **Given** a round is in progress, **When** the player attempts to change the language, **Then** the language option is unavailable until the round ends.

---

### User Story 3 - Start a new round after a game ends (Priority: P3)

After a round ends (win or loss), the player can start a new round without restarting the application, reusing or adjusting their previous settings.

**Why this priority**: Improves replayability and session flow, but the game is fully playable one round at a time without it.

**Independent Test**: Can be tested by finishing a round (win or loss) and starting a new one, verifying the grid resets and a new target word is chosen.

**Acceptance Scenarios**:

1. **Given** a round has ended, **When** the player chooses to play again, **Then** a new round starts with a fresh grid and a new target word matching the current settings.

---

### Edge Cases

- **Wrong-length guess** (shorter or longer than the selected word length): the guess cannot be validated; it is rejected and no attempt is consumed. (User-confirmed)
- **Invalid characters** (digits, symbols, spaces): input is restricted to letters A–Z; such characters cannot be entered. Accented characters are normalized to their base letter (see FR-013). (User-confirmed)
- **Repeated letters in a guess** (e.g., two identical letters where the target contains only one): each target letter occurrence is matched at most once — the first occurrence is colored green/orange, surplus occurrences are colored red (standard Wordle rule, see FR-015). (User-confirmed)
- **Empty input**: cannot be validated (fails both the length and dictionary checks); no attempt is consumed. (User-confirmed)
- **OS language not supported** (neither French nor English): the game defaults to English. (User-confirmed)
- **Language switch mid-round**: not allowed; the language can only be changed on the starting page, before a round begins. (User-confirmed)

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST allow the player to select a target word length between 7 and 10 letters (inclusive) before starting a round.
- **FR-002**: System MUST display the game as a grid where each row corresponds to one guess and each column to one letter position.
- **FR-003**: Players MUST be able to type a word using the keyboard and validate it to submit a guess.
- **FR-004**: System MUST color each letter of a validated guess: green when the letter is in the target word at the same position, orange when the letter is in the target word at a different position, red when the letter is not in the target word.
- **FR-005**: System MUST limit the number of attempts per round to 8.
- **FR-006**: System MUST declare a win when the player guesses the target word within the allowed attempts, and a loss when attempts are exhausted; on loss, the target word MUST be revealed.
- **FR-007**: System MUST default the game language to the operating system language on first launch when it is French or English; otherwise the game MUST default to English.
- **FR-008**: System MUST provide a settings menu on the starting page where the player can change the game language; the language MUST NOT be changeable while a round is in progress.
- **FR-009**: System MUST support French and English for target words at launch, with the architecture allowing additional languages to be added later.
- **FR-010**: System MUST select a random target word of the chosen length in the active language at the start of each round.
- **FR-011**: System MUST validate each guessed word against the active language's dictionary; guesses that are not valid words MUST be rejected with a player-facing message and MUST NOT consume an attempt.
- **FR-012**: System MUST allow the player to start a new round after a round ends.
- **FR-013**: System MUST restrict keyboard input to letters A–Z; digits, symbols, and spaces MUST NOT be accepted. Accented characters MUST be normalized to their base letter (é→e, è→e, ê→e, à→a, ç→c, etc.) on both target words and guesses, so that comparison and win detection operate on accent-free forms.
- **FR-014**: System MUST reject guesses whose length differs from the selected word length; rejected guesses MUST NOT consume an attempt.
- **FR-015**: System MUST evaluate repeated letters so that each occurrence of a letter in the target word is matched at most once: exact-position matches are colored green first; remaining guess letters are colored orange only while an unmatched occurrence of that letter remains in the target word, otherwise red.

### Key Entities *(include if feature involves data)*

- **Word**: A target or guess word; attributes: letter sequence, language, length (7–10).
- **Round**: One play session; attributes: target word, selected word length, attempts used, attempts remaining, status (in progress / won / lost), ordered list of guesses.
- **Guess**: One player submission within a round; attributes: submitted word, per-letter evaluation result (correct position / wrong position / absent).
- **Settings**: Player preferences; attributes: preferred language, preferred word length.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player can complete a full round (from launch to win or loss) in under 5 minutes.
- **SC-002**: 100% of validated guesses display color feedback consistent with the stated rules (green / orange / red) for every letter.
- **SC-003**: Players can identify which letters are correctly placed, misplaced, or absent from the feedback alone, without external explanation, in a usability test with at least 5 participants.
- **SC-004**: The game correctly enforces the attempt limit in 100% of rounds (no extra guesses accepted after the limit is reached).
- **SC-005**: Changing the language in settings results in target words drawn from the selected language in 100% of subsequent rounds.

## Assumptions

- The game is a single-player, offline desktop application; no network connectivity is required.
- Word lists (dictionaries) for each supported language are bundled with the application.
- The target word is chosen randomly from words of the selected length in the active language.
- Color feedback follows the conventional Wordle/Oxymot convention; repeated-letter scoring follows the standard "each target letter matched at most once" rule (FR-015). (User-confirmed)
- Settings (language and word length) are accessed from the starting page; the language cannot be changed mid-round. (User-confirmed)
- Accents are normalized to base letters (é→e, è→e, ê→e, à→a, ç→c, etc.) on both target words and guesses; input remains A–Z only and comparison operates on normalized forms. (User-confirmed)
