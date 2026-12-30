# Data Model: Expand Curated Dictionaries

Phase 1 output for feature 013. Defines the entities and validation rules for the expanded curated dictionaries.

## Entities

### Curated Dictionary Entry (format v2, unchanged)

A single row in `fr-curated.txt` or `en-curated.txt`.

| Field | Type | Constraints |
|-------|------|-------------|
| `word` | string | Normalized (NFD, strip marks, uppercase), pure A-Z, 7–10 letters, unique within file |
| `tier` | enum | `E` (Easy), `M` (Medium), `H` (Hard) |
| `definition` | string | Non-empty; must not contain the target word as a whole token (V-D4, case/accent-insensitive) |

**Relationships**:
- Each entry's `word` MUST exist in the corresponding full acceptance dictionary (`fr.txt` or `en.txt`) — validated by V-D6.
- Entries are indexed at runtime by `(length, tier)` for target selection (feature 008, `CuratedDictionary.by_length_tier`).

### Full Acceptance Dictionary (format v1, unchanged)

The complete word list (`fr.txt` ~200K words, `en.txt` ~214K words). Role: guess acceptance only (feature 008 R-05). Source of candidate words for curated expansion.

| Field | Type | Constraints |
|-------|------|-------------|
| `word` | string | Normalized, pure A-Z, 7–10 letters |

### Frequency List (new maintainer input)

A ranked word list used for tier assignment and candidate filtering.

| Field | Type | Constraints |
|-------|------|-------------|
| `word` | string | Normalized form matching the acceptance dictionary normalization |
| `rank` | integer | Frequency rank (1 = most frequent); lower = more frequent |

**Sources**:
- French: Lexique383 (CC BY-SA 4.0) — `scripts/frequency-lists/fr-lexique383.txt`
- English: OpenSubtitles-derived frequency list (MIT) — `scripts/frequency-lists/en-frequency.txt`

### Tier Override (new maintainer input)

Optional per-word tier reassignment, same pattern as `definition-overrides-fr.tsv`.

| Field | Type | Constraints |
|-------|------|-------------|
| `word` | string | Normalized form |
| `tier` | enum | `E`, `M`, or `H` |

**File**: `scripts/tier-overrides-<lang>.tsv` (optional; absent = no overrides).

## Validation Rules (enforced by existing `prepare-curated.py`, unchanged)

| Rule | Description |
|------|-------------|
| V-D1 | Format: header `# oxymot-dictionary-format: 2`; 3 tab-separated fields per line; tier in {E,M,H} |
| V-D2 | Word: normalized form is pure A-Z, 7–10 letters; no duplicates |
| V-D3 | Definition: non-empty |
| V-D4 | Non-containment: no whole-word token of the normalized definition equals the normalized word |
| V-D5 | Coverage: ≥10 entries per (language, tier, length) cell — 24 cells, ≥240 total |
| V-D6 | Acceptance: every curated word MUST exist in the v1 acceptance list |

## New Validation Rules (enforced by `expand-curated.py`)

| Rule | Description |
|------|-------------|
| V-E1 | Selection: every selected word MUST exist in both the full acceptance dictionary AND the frequency list |
| V-E2 | Tier assignment: tier MUST be derived from frequency rank thirds, unless overridden by the tier override file or preserved from an existing curated entry |
| V-E3 | Coverage target: each (tier, length) cell SHOULD reach 50 entries (12 cells × 50 = 600 new entries per language, satisfying FR-001/FR-002 and, with preserved existing entries, FR-003's ≥150 per tier); script warns if a cell cannot be filled and reports the shortfall |
| V-E4 | Preservation: all existing curated entries MUST be retained (FR-010); their tiers are preserved unless a tier override explicitly changes them |
| V-E5 | Definition: every emitted entry MUST have a non-empty definition passing the V-D4 non-containment rule (pre-filtered during selection, re-validated by `prepare-curated.py`) |

## State Transitions

None — this is a build-time data pipeline, not a runtime state machine. The curated dictionary files are regenerated atomically (temp file + rename) only on successful validation.
