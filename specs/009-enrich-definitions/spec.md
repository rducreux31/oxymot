# Feature Specification: Enriched Dictionary Definitions

**Feature Branch**: `009-enrich-definitions`

**Created**: 2026-12-30

**Status**: Draft — **Scope revision 2026-12-30 (user decision)**: first delivery is
**French-only** (Wiktionnaire → `fr-curated.txt`); the English phase is deferred to a
later increment. Requirements mentioning both languages apply to French in this increment.

**Input**: User description: "enrichir les définitions des mots du dictionnaire en utilisant une source ouverte. La définition ne doit pas contenir le mot cible"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See a real definition during a round (Priority: P1)

A player who reveals a letter or requests help during a round sees a genuine definition of the target word, sourced from an open reference work, instead of the current generic placeholder ("Common word." / "Mot courant."). The definition helps the player understand the word's meaning without ever revealing the word itself.

**Why this priority**: This is the core player-facing value of the request. The help/reveal mechanics already exist (features 001, 003); only the definition content changes.

**Independent Test**: Can be fully tested by starting rounds in each language and difficulty, revealing letters, and verifying that the displayed definition is a real, word-specific definition that does not contain the target word. Delivers meaningful help to the player.

**Acceptance Scenarios**:

1. **Given** a round is in progress, **When** the player reveals a letter or requests help, **Then** the displayed definition is specific to the target word (not a generic placeholder).
2. **Given** a definition is displayed during a round, **When** the player reads it, **Then** the definition does not contain the target word (in any letter case).
3. **Given** a round ends (win or loss), **When** the target word is revealed, **Then** its definition remains consistent with what was shown during the round.

---

### User Story 2 - Play offline with enriched definitions in both languages (Priority: P2)

A player plays entirely offline. The enriched definitions for both the French and English curated dictionaries are bundled with the application, so no network connection is ever needed during play.

**Why this priority**: The application is a desktop GNOME game with no online account or service; bundling keeps the offline experience guaranteed and avoids runtime dependency on external services.

**Independent Test**: Can be fully tested by disconnecting from the network, playing rounds in both languages, and confirming definitions are displayed. Delivers uninterrupted offline play.

**Acceptance Scenarios**:

1. **Given** the application is installed, **When** the player plays a round without network connectivity, **Then** definitions are displayed normally.
2. **Given** the player switches the active language, **When** a round starts in the other language, **Then** definitions come from that language's enriched curated dictionary.

---

### User Story 3 - Regenerate enriched dictionaries as a maintainer (Priority: P3)

A maintainer regenerates the enriched curated dictionaries by running a documented procedure that fetches definitions from the open source, filters out any definition containing its target word, and writes the updated dictionary files with proper attribution.

**Why this priority**: Keeps the data pipeline reproducible and auditable, but is not player-facing; it can follow the player-facing stories.

**Independent Test**: Can be fully tested by following the documented procedure on a clean checkout and verifying the regenerated dictionaries pass the automated definition checks. Delivers maintainable data.

**Acceptance Scenarios**:

1. **Given** a clean checkout, **When** the maintainer runs the documented regeneration procedure, **Then** the curated dictionary files are updated with sourced definitions.
2. **Given** a regenerated dictionary, **When** the automated checks run, **Then** no definition contains its target word and attribution is recorded.

---

### Edge Cases

- What happens when a word has no entry in the open source? The word keeps its existing placeholder definition (or is flagged for review); the game must never crash or show an empty definition.
- What happens when a sourced definition contains the target word (or an obvious inflection of it)? The definition is rejected and the next candidate definition is tried; if none qualifies, the placeholder fallback applies.
- What happens when the source offers several definitions for one word? The shortest suitable definition is preferred to keep the help concise.
- What happens when the open source is unreachable during regeneration? The procedure fails with a clear message and leaves existing dictionary files untouched.
- How are homographs (same spelling, different meanings) handled? Any definition that does not contain the target word is acceptable; the game does not disambiguate meaning.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Every entry of the French and English curated dictionaries MUST carry a definition sourced from Wiktionary (English) and Wiktionnaire (French), both published under CC BY-SA; the source's attribution and share-alike terms MUST be honored when redistributing the definitions.
- **FR-002**: A definition MUST NOT contain its target word, compared case-insensitively; definitions violating this rule MUST be rejected during enrichment.
- **FR-003**: Enrichment MUST happen at dictionary-generation time and produce bundled dictionary files, so that definitions are available offline during play; no runtime network lookup is performed.
- **FR-004**: Words for which no qualifying definition is found MUST keep a non-empty fallback definition so the game never displays an empty definition.
- **FR-005**: The regeneration procedure MUST be documented and reproducible from a clean checkout, and MUST leave existing files untouched when the source is unreachable.
- **FR-006**: The attribution and license of the definition source MUST be recorded in `data/dictionaries/NOTICE.md` and anywhere the definitions are redistributed.
- **FR-007**: Definitions displayed during a round MUST comply with the constitution: they never reveal the target word, its letters, or revealed positions.
- **FR-008**: The existing dictionary file format (word, tier, definition) MUST remain readable by the game; enriched files MUST NOT break existing loading.

### Key Entities *(include if feature involves data)*

- **Dictionary entry**: a word, its difficulty tier, and its definition; the definition is the attribute being enriched.
- **Definition source**: the open reference work providing definitions, with its license and attribution requirements.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of definitions bundled in the curated dictionaries pass an automated check confirming they do not contain their target word (case-insensitive).
- **SC-002**: At least 90% of curated dictionary entries carry a word-specific definition (no generic placeholder) after enrichment, for each language.
- **SC-003**: A player can complete a round offline and see a word-specific definition at every help/reveal action, in both languages.
- **SC-004**: A maintainer can regenerate the enriched dictionaries from a clean checkout by following documented instructions, with no manual per-word editing.

## Assumptions

- Definitions come from Wiktionary (English) and Wiktionnaire (French), both CC BY-SA; attribution is recorded in `data/dictionaries/NOTICE.md` and the definitions are redistributed under the same license (confirmed by the user, 2026-12-30).
- Enrichment happens at dictionary-generation time and the enriched files are bundled with the application; play is fully offline (confirmed by the user, 2026-12-30).
- The existing curated dictionaries (format v2) and their tier assignments remain unchanged; only the definition column is enriched.
- Definitions are displayed in the same places they are displayed today (help/reveal and round end); no new UI is introduced by this feature.
- Inflected forms present in the dictionaries (e.g., plural or conjugated forms) may share or derive definitions from their lemma when the source has no direct entry.
