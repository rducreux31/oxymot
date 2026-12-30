# Feature Specification: Expand Curated Dictionaries (Both Languages)

**Feature Branch**: `013-expand-curated-dictionaries`

**Created**: 2026-12-30

**Status**: Draft

**Input**: User description: "enrichir le dictionaire dans les deux langues"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play with a larger word selection in French (Priority: P1)

A French-speaking player starts rounds and encounters a wider variety of target words than the current ~120 curated entries. The expanded French curated dictionary offers more words per difficulty tier (E/M/H) and per word length (7–10 letters), reducing repetition across sessions.

**Why this priority**: The core player-facing value — more word variety in the primary language. The game already works; only the word pool grows.

**Independent Test**: Can be fully tested by playing multiple rounds in French across all difficulty tiers and confirming that the target word pool is significantly larger than before, with words distributed across tiers and lengths. Delivers increased replay value.

**Acceptance Scenarios**:

1. **Given** the French curated dictionary is expanded, **When** the player starts rounds in French at any difficulty, **Then** target words are drawn from a pool at least 5× larger than the previous ~120 entries.
2. **Given** the expanded French dictionary, **When** the player filters by difficulty tier (Easy/Medium/Hard), **Then** each tier contains a balanced, playable set of words (not dominated by a single length or obscurity level).
3. **Given** a round in French, **When** a target word is selected, **Then** its definition is present and does not contain the target word (consistent with feature 009 rules).

---

### User Story 2 - Play with a larger word selection in English (Priority: P1)

An English-speaking player starts rounds and encounters a wider variety of target words than the current ~120 curated entries. The expanded English curated dictionary offers more words per difficulty tier (E/M/H) and per word length (7–10 letters).

**Why this priority**: Same core value as P1 French — the application is bilingual and both languages deserve parity in word variety.

**Independent Test**: Can be fully tested by playing multiple rounds in English across all difficulty tiers and confirming that the target word pool is significantly larger than before. Delivers increased replay value.

**Acceptance Scenarios**:

1. **Given** the English curated dictionary is expanded, **When** the player starts rounds in English at any difficulty, **Then** target words are drawn from a pool at least 5× larger than the previous ~120 entries.
2. **Given** the expanded English dictionary, **When** the player filters by difficulty tier (Easy/Medium/Hard), **Then** each tier contains a balanced, playable set of words.
3. **Given** a round in English, **When** a target word is selected, **Then** its definition is present and does not contain the target word.

---

### User Story 3 - Regenerate expanded dictionaries as a maintainer (Priority: P2)

A maintainer regenerates the expanded curated dictionaries by running a documented procedure that selects words from the full dictionaries (`fr.txt`, `en.txt`), assigns difficulty tiers, fetches or writes definitions, and writes the updated curated files with proper attribution.

**Why this priority**: Keeps the data pipeline reproducible and auditable, but is not player-facing; it supports the player-facing stories.

**Independent Test**: Can be fully tested by following the documented procedure on a clean checkout and verifying the regenerated dictionaries pass automated checks (format, tier balance, definition rules). Delivers maintainable data.

**Acceptance Scenarios**:

1. **Given** a clean checkout, **When** the maintainer runs the documented regeneration procedure, **Then** the curated dictionary files are updated with the expanded word sets for both languages.
2. **Given** regenerated dictionaries, **When** the automated checks run, **Then** format v2 compliance, tier distribution, and definition rules (no target word in definition) all pass.

---

### Edge Cases

- What happens when a word from the full dictionary has no definition available? The word is either excluded from the curated set or keeps a non-empty placeholder definition; the game must never display an empty definition.
- What happens when a sourced definition contains the target word? The definition is rejected and the next candidate is tried; if none qualifies, the word is excluded or keeps a placeholder (consistent with feature 009).
- How are difficulty tiers assigned to new words? Tiers MUST be assigned using a documented, reproducible criterion (e.g., word frequency, length, or a curated list); the assignment must not be arbitrary.
- What happens when the expanded dictionary creates imbalance across tiers or lengths? The regeneration procedure MUST report per-tier and per-length counts and warn on any shortfall against the per-cell target; the existing validator floor (V-D5, ≥10 entries per (tier, length) cell, enforced by `prepare-curated.py --strict`) remains the hard guarantee of playability.
- How are proper nouns, abbreviations, or offensive words handled? The selection criteria MUST document whether such words are included or excluded.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The French curated dictionary (`fr-curated.txt`) MUST be expanded from ~120 entries to at least 600 entries (a 5× increase), drawn from the full French dictionary (`fr.txt`).
- **FR-002**: The English curated dictionary (`en-curated.txt`) MUST be expanded from ~120 entries to at least 600 entries (a 5× increase), drawn from the full English dictionary (`en.txt`).
- **FR-003**: Each expanded curated dictionary MUST maintain a balanced distribution across difficulty tiers (E/M/H), with each tier containing at least 150 words.
- **FR-004**: Each expanded curated dictionary MUST cover all supported word lengths (7, 8, 9, 10 letters), with each length represented in every tier.
- **FR-005**: Every entry in the expanded curated dictionaries MUST carry a non-empty definition that does not contain its target word (case-insensitive), consistent with feature 009 rules.
- **FR-006**: The dictionary file format (format v2: `WORD\tTIER\tdefinition`) MUST remain unchanged; expanded files MUST NOT break existing loading.
- **FR-007**: The regeneration procedure MUST be documented and reproducible from a clean checkout.
- **FR-008**: Words selected for the expanded dictionaries MUST exist in the corresponding full dictionary (`fr.txt` or `en.txt`) to guarantee they are valid accepted words.
- **FR-009**: Tier assignment criteria MUST be documented and reproducible; arbitrary or manual per-word tier assignment is not acceptable at scale.
- **FR-010**: The expansion MUST preserve existing entries (the original ~120 words per language remain in the curated set unless explicitly removed for quality reasons, documented in the regeneration notes).

### Key Entities *(include if feature involves data)*

- **Curated dictionary entry**: a word, its difficulty tier (E/M/H), and its definition; the primary data being expanded.
- **Full dictionary**: the complete accepted word list (`fr.txt`, `en.txt`) from which curated words are selected.
- **Difficulty tier**: classification of a word as Easy (E), Medium (M), or Hard (H) based on documented criteria.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The French curated dictionary contains at least 600 entries (up from ~120), with each difficulty tier (E/M/H) containing at least 150 words.
- **SC-002**: The English curated dictionary contains at least 600 entries (up from ~120), with each difficulty tier (E/M/H) containing at least 150 words.
- **SC-003**: 100% of definitions in both expanded curated dictionaries pass an automated check confirming they do not contain their target word (case-insensitive).
- **SC-004**: All supported word lengths (7–10 letters) are represented in every difficulty tier for both languages.
- **SC-005**: A player can complete rounds offline in both languages and encounter significantly more word variety than before (target: at least 5× more unique target words available).
- **SC-006**: A maintainer can regenerate the expanded curated dictionaries from a clean checkout by following documented instructions, with no manual per-word editing required.

## Assumptions

- The full dictionaries (`fr.txt` with ~200K words, `en.txt` with ~214K words) contain sufficient valid words to support a 5× expansion of the curated sets.
- Definitions for new English words will need to be sourced (e.g., from Wiktionary, consistent with feature 009 for French) or written as project-original content; the choice of definition source for English is deferred to the planning phase.
- Tier assignment will use a reproducible heuristic (e.g., word frequency lists, length-based rules, or a combination); the specific criterion is deferred to the planning phase.
- The existing ~120 curated words per language are retained in the expanded sets unless a quality issue is discovered during regeneration.
- The expansion targets curated dictionaries only; the full dictionaries (`fr.txt`, `en.txt`) remain unchanged.
