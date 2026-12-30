# Feature Specification: Default Difficulty Selected at Startup

**Feature Branch**: `011-default-difficulty-selection`

**Created**: 2026-12-30

**Status**: Ready

**Input**: User description: "bug : au démarrage de l'application, aucun niveau de difficulté n'est sélectionné par défaut (affiche None)"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A difficulty level is pre-selected when the application starts (Priority: P1)

When the player launches the application and the starting page is displayed, a difficulty level (Easy, Medium, or Hard) is already selected in the difficulty selector — the selector never shows "None" or any empty state. The pre-selected level is the player's last used difficulty if one was saved from a previous session; otherwise it is the default difficulty (Medium, as defined in the difficulty modes specification). The player can start a round immediately without having to touch the difficulty selector, and the round uses the displayed difficulty.

**Why this priority**: This is the entire bug fix. Showing "None" at startup contradicts the difficulty modes specification (which states a default difficulty of Medium applies when none has been selected) and forces the player to perform an extra action before every first round. It also creates ambiguity: the player cannot tell which difficulty a round will use.

**Independent Test**: Can be fully tested by launching the application fresh (no saved preference) and verifying that the difficulty selector displays "Medium" (not "None") and that a round started immediately uses Medium words; then by selecting "Hard", quitting, relaunching, and verifying the selector displays "Hard". Delivers a coherent, immediately playable starting state.

**Acceptance Scenarios**:

1. **Given** the application has just been installed or no difficulty preference has ever been saved, **When** the starting page is displayed, **Then** the difficulty selector shows "Medium" selected (never "None" or an empty state).
2. **Given** a difficulty preference was saved in a previous session, **When** the application starts and the starting page is displayed, **Then** the difficulty selector shows the saved difficulty selected.
3. **Given** the starting page is displayed with a difficulty pre-selected, **When** the player starts a round without changing the selector, **Then** the round uses the difficulty shown in the selector.
4. **Given** the starting page is displayed, **When** the player looks at the difficulty selector, **Then** exactly one difficulty option is visibly selected at all times.

---

### User Story 2 - The displayed difficulty always matches the applied difficulty (Priority: P2)

The difficulty shown in the selector and the difficulty actually used for the next round never diverge. If the player changes the selection, the new choice is reflected immediately and applies to the next round; if the player leaves it untouched, the pre-selected value applies. There is no hidden fallback difficulty that differs from what the selector displays.

**Why this priority**: The root cause of the reported bug is a mismatch between the displayed selection state and the effective difficulty. Guaranteeing consistency prevents the same class of bug from reappearing in other forms (e.g., selector shows Medium but round uses Hard).

**Independent Test**: Can be tested by, for each difficulty level, setting the selector to that level, starting a round, and verifying the target word belongs to the corresponding frequency tier; repeated across application restarts. Delivers trustworthy difficulty display.

**Acceptance Scenarios**:

1. **Given** the selector displays a given difficulty, **When** a round starts, **Then** the target word is drawn from that difficulty's tier.
2. **Given** the player changes the difficulty selection on the starting page, **When** the change is made, **Then** the selector immediately shows the new difficulty as selected and the next round uses it.

---

### Edge Cases

- What happens when a saved difficulty preference exists but is invalid or corrupted (e.g., references a difficulty that no longer exists)? The selector MUST fall back to the default difficulty (Medium) rather than showing "None" or crashing.
- What happens when the application is upgraded from a version that never saved a difficulty preference? The first launch after upgrade behaves like a fresh install: Medium is pre-selected.
- Can the player still deliberately choose "no difficulty"? No — "None" is not a valid selectable state; the selector always has exactly one active difficulty.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The difficulty selector MUST always display exactly one selected difficulty level (Easy, Medium, or Hard) whenever the starting page is visible; displaying "None" or any empty selection state is not allowed.
- **FR-002**: On application startup, the selector MUST pre-select the difficulty saved from the previous session if one exists.
- **FR-003**: On application startup, when no difficulty has ever been saved, the selector MUST pre-select the default difficulty (Medium).
- **FR-004**: When a saved difficulty preference is missing, invalid, or refers to an unknown level, the selector MUST fall back to the default difficulty (Medium) instead of showing an empty state.
- **FR-005**: A round started without any player interaction with the selector MUST use the difficulty displayed in the selector.
- **FR-006**: The difficulty displayed in the selector MUST always match the difficulty that will be applied to the next round (no hidden fallback differing from the display).
- **FR-007**: Selecting a different difficulty on the starting page MUST update the displayed selection immediately and apply to the next round, and MUST be saved for the next application launch.

### Key Entities *(include if feature involves data)*

- **Difficulty preference**: the player's chosen difficulty level (Easy, Medium, or Hard), persisted across sessions; absent on first launch, in which case the default (Medium) applies.
- **Difficulty level**: one of the three tiers defined by the difficulty modes feature (Easy, Medium, Hard), each associated with a word frequency tier in the curated dictionary.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of application launches display a starting page with exactly one difficulty level visibly selected — "None" or an empty selector never appears.
- **SC-002**: A player can start a first round immediately after launch (0 interactions with the difficulty selector) and the round uses the displayed difficulty.
- **SC-003**: After selecting a difficulty and relaunching the application, the selector shows that difficulty in 100% of cases.
- **SC-004**: In manual validation, the difficulty displayed in the selector matches the tier of the target word drawn for the round in 100% of tested rounds across all three levels.

## Assumptions

- The default difficulty is Medium, consistent with the difficulty modes specification ("Given no difficulty has ever been selected, a default difficulty (Medium) applies").
- A difficulty preference is expected to be persisted across sessions (as introduced by the difficulty modes feature); this bug fix assumes that persistence exists and only corrects the initial display/selection state.
- "None" is not a valid difficulty and MUST NOT be offered as a selectable option.
- This fix is limited to the starting page difficulty selector; in-round difficulty locking rules from the difficulty modes specification remain unchanged.
- IHM rendering and navigation are validated manually, per the temporary exception in the project constitution; game-logic and settings behavior are covered by automated tests.
