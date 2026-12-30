# Feature Specification: Difficulty Modes & Curated Dictionary

**Feature Branch**: `008-difficulty-modes`

**Created**: 2026-12-30

**Status**: Draft

**Input**: User description: "créer des modes de difficulté. Facile = mots les plus courants dans la langue cible, Moyen = mots moins fréquents, Difficile = mots soutenus, rares dans la langue. Construire notre propre dictionnaire où chaque mot est associé à une définition (s'assurer que le mot n'est pas dans la définition)"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Select a difficulty level before a round (Priority: P1)

A player opens the settings on the starting page and chooses a difficulty level — Easy, Medium, or Hard — before starting a round. Easy rounds draw the target word from the most common words of the active language, Medium from less frequent words, and Hard from sustained, rare words. The difficulty cannot be changed while a round is in progress.

**Why this priority**: This is the core of the request. Without selectable difficulty tiers, the feature delivers no player-facing value.

**Independent Test**: Can be fully tested by selecting each difficulty level, starting rounds, and verifying that target words belong to the expected frequency tier (verifiable via the curated dictionary's tier assignment). Delivers adjustable challenge.

**Acceptance Scenarios**:

1. **Given** the starting page is displayed, **When** the player selects "Easy" difficulty and starts a round, **Then** the target word is drawn from the most frequent words of the active language.
2. **Given** the starting page is displayed, **When** the player selects "Medium" difficulty and starts a round, **Then** the target word is drawn from less frequent words of the active language.
3. **Given** the starting page is displayed, **When** the player selects "Hard" difficulty and starts a round, **Then** the target word is drawn from sustained, rare words of the active language.
4. **Given** a round is in progress, **When** the player attempts to change the difficulty, **Then** the difficulty option is unavailable until the round ends.
5. **Given** no difficulty has ever been selected, **When** the player starts a first round, **Then** a default difficulty (Medium) applies.

---

### User Story 2 - Curated dictionary with definitions (Priority: P2)

The project maintains its own dictionary for each supported language, where every word is associated with a definition. Each definition is validated so that it does not contain the word it defines. Words keep the existing normalization rules (uppercase A–Z, 7–10 letters) and are classified into a difficulty tier based on their frequency in the language.

**Why this priority**: The curated dictionary is the data foundation that makes the difficulty tiers meaningful and enables definitions; without it, Story 1 has no word source. It is independently testable through automated validation of the dictionary files.

**Independent Test**: Can be fully tested by running the dictionary validation over every entry: format rules, tier assignment present, definition present, and definition not containing the defined word. Delivers a verified, self-owned word resource.

**Acceptance Scenarios**:

1. **Given** a dictionary entry, **When** validation runs, **Then** the entry has a word, a language, a difficulty tier, and a non-empty definition.
2. **Given** a dictionary entry whose definition contains the defined word (in any letter-case or accent-normalized form), **When** validation runs, **Then** the entry is rejected and reported.
3. **Given** a dictionary entry, **When** validation runs, **Then** the word follows the existing normalization rules (uppercase A–Z only, 7–10 letters, no duplicates).
4. **Given** the curated dictionary for a language, **When** validation runs, **Then** every difficulty tier contains words for each selectable word length (7–10 letters).

---

### User Story 3 - See the definition of the target word (Priority: P2)

During a round, the definition of the target word is displayed on the game page, visible from the start of the round until it ends. The player must find the word that matches this definition — the definition is the primary clue, complementing the existing letter-feedback mechanics (user-confirmed 2026-12-30). Because the definition is visible while playing, it MUST NOT contain the target word or an obvious inflected form, otherwise the answer would be given away. At the end of a completed round, the definition remains displayed alongside the revealed word.

**Why this priority**: The definition is the core of the intended gameplay: the player deduces the target word from its meaning. It realizes the value of the definitions collected in Story 2 and depends on that data.

**Independent Test**: Can be tested by starting a round and verifying that the definition of the target word is displayed on the game page throughout the round, that it does not contain the target word, and that it is still shown with the revealed word at round end.

**Acceptance Scenarios**:

1. **Given** a round is in progress, **When** the game page is displayed, **Then** the definition of the target word is visible for the whole duration of the round.
2. **Given** a round is in progress, **When** the player reads the definition, **Then** the definition does not contain the target word (in any letter-case or accent-normalized form).
3. **Given** a round is lost, **When** the target word is revealed, **Then** its definition is displayed with it.
4. **Given** a round is won, **When** the round ends, **Then** the definition of the target word is displayed with the win confirmation.
5. **Given** a round is abandoned, **When** the round ends, **Then** the end-round dialog shows neither the target word nor its definition.

Note: displaying the target word on a win is pre-existing end-of-round behavior (contracts/ui.md marks it "existing"); this feature only adds the definition alongside it, on win and loss. Constitution principle V (v2.1.0, amended 2026-12-30) reflects this.

---

### Edge Cases

- **Difficulty changed mid-round**: not allowed; the difficulty can only be changed on the starting page, before a round begins (same rule as language).
- **Definition containing the defined word**: the entry fails validation at dictionary preparation time and must be fixed before shipping; such an entry never reaches the bundled dictionary. Gameplay-critical now that definitions are visible during play (FR-012).
- **Definition visible during play**: the definition is shown on the game page from round start until the round ends; it must never contain the target word or an obvious inflected form, otherwise the round is trivialized (prevented at preparation time, FR-007).
- **Tier too small for a word length**: if a difficulty tier lacks words of the selected length in the active language, validation fails at preparation time (see Story 2, scenario 4) — the situation is prevented rather than handled at runtime.
- **Guess not in the acceptance list**: the guess is rejected with a message and no attempt is consumed (existing behavior, see FR-008). (User-confirmed)
- **Logging**: structured logs must not contain the target word, its definition, or the player's guesses (extends constitution principle V to definitions).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provide three difficulty levels: Easy, Medium, and Hard.
- **FR-002**: System MUST allow the player to select the difficulty level on the starting page before a round begins.
- **FR-003**: Easy MUST draw target words from the most frequent words of the active language; Medium from less frequent words; Hard from sustained, rare words of the active language.
- **FR-004**: The difficulty level MUST NOT be changeable while a round is in progress.
- **FR-005**: System MUST use a project-owned curated dictionary for each supported language (French, English), replacing the current third-party word lists as the source of target words.
- **FR-006**: Each dictionary entry MUST associate a word with a definition in the same language.
- **FR-007**: A definition MUST NOT contain the word it defines (in any letter-case or accent-normalized form); entries violating this rule MUST be rejected at dictionary preparation time. This rule is gameplay-critical: the definition is visible during the round (FR-012), so any containment — including obvious inflected forms, reported as warnings — would give the answer away.
- **FR-008**: Player guesses MUST be validated against a large acceptance word list per language (coverage within ±10% of the previous list's word count per language), kept separate from the curated dictionary; target words are drawn only from the curated dictionary. A guess not in the acceptance list is rejected with a message and no attempt is consumed (existing behavior preserved). (User-confirmed)
- **FR-009**: Dictionary words MUST follow the existing normalization rules: uppercase A–Z only, accents stripped, 7–10 letters, no duplicates.
- **FR-010**: Each dictionary entry MUST be assigned exactly one difficulty tier, based on the word's frequency in its language, determined at dictionary preparation time.
- **FR-011**: The target word of a round MUST be drawn from entries matching the active language, the selected word length, and the selected difficulty tier.
- **FR-012**: System MUST display the definition of the target word on the game page throughout the round (from round start to round end) — it is the clue from which the player deduces the word (user-confirmed 2026-12-30); the definition MUST also be displayed with the revealed word at the end of every completed round (win or loss), and MUST NOT appear in the end-round dialog of an abandoned round.
- **FR-013**: Structured logs MUST NOT contain the target word, its definition, or the player's guesses.
- **FR-014**: The curated dictionary format MUST be versioned (constitution principle VI), like the existing dictionary format v1.
- **FR-015**: All bundled dictionary data MUST be distributed under licenses compatible with public distribution (Flatpak/Snap), with attribution recorded in the bundled NOTICE file. The French acceptance list MUST be sourced from a verified **MPL 2.0 Dicollecte-derived list** (Dicollecte via the LibreOffice dictionaries mirror); the current GPL-3.0-derived list (LouanBen/wordle-fr) is a development-only deviation and MUST be replaced before any public release.

### Key Entities *(include if feature involves data)*

- **Dictionary Entry**: a word in a given language, with its definition, its difficulty tier (Easy/Medium/Hard), and its letter count; unique per (language, word).
- **Difficulty Level**: one of Easy, Medium, Hard; classifies words by frequency in the language (most common / less frequent / sustained or rare).
- **Round Settings**: the player's current language, word length, and difficulty level, fixed when the round starts.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player can select a difficulty level and start a round in under 30 seconds from the starting page.
- **SC-002**: 100% of curated dictionary entries pass automated validation (format, normalization, tier present, definition present, definition not containing the defined word) before each release.
- **SC-003**: For each supported language and each difficulty tier, the curated dictionary contains at least 50 words per selectable word length (7–10 letters), so rounds never repeat words too quickly.
- **SC-004**: In automated tests, 100% of drawn target words match the active language, selected word length, and selected difficulty tier.
- **SC-005**: In 100% of rounds, the definition of the target word is visible on the game page throughout the round and does not contain the target word; it is also displayed at the end of every completed round (win or loss).

## Assumptions

- Difficulty affects only the choice of the target word; the number of attempts (8) and other game rules remain unchanged.
- The default difficulty when the player has never chosen one is Medium.
- Frequency classification is performed at dictionary preparation time using frequency lists for French and English; the runtime only reads the assigned tier.
- The definition of the target word is displayed during the whole round on the game page, as the clue from which the player deduces the word (user-confirmed 2026-12-30); the existing guess mechanics (8 attempts, letter feedback) are unchanged. Because the definition is visible during play, the non-containment rule (FR-007) is gameplay-critical.
- The curated dictionary will be significantly smaller than the current ~200k-word lists; building and validating it is part of this feature's scope. The current large word lists are retained as guess-acceptance lists only (FR-008, user-confirmed); the French one is regenerated from the MPL 2.0 Dicollecte source (LibreOffice dictionaries mirror) to lift the GPL-3.0 deviation (FR-015, user-confirmed 2026-12-30).
- The existing dictionary format versioning approach (header line `# oxymot-dictionary-format: N`) is reused for the curated dictionary, with a new format version.
