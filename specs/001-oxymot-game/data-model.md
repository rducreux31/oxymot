# Data Model: Multilingual Oxymot Game

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Source**: Entities extracted from [spec.md](./spec.md) → Key Entities; validation rules from FR-001…FR-015.

All entities live in the GTK-free libraries (`liboxymot-core`, `liboxymot-dict`) per constitution principle I. The UI only renders them.

---

## Entity: Word

**Library**: `liboxymot-core` (`src/core/word.vala`)
**Represents**: A target or guess word in normalized form.

| Field | Type | Rules |
|-------|------|-------|
| `letters` | `string` | Uppercase A–Z only, accent-normalized (FR-013); length 1–10 at library level, 7–10 at game level (FR-001) |
| `language` | `Language` enum | `FR` or `EN` (FR-009) |
| `length` | `int` | Derived from `letters.length`; game-level range 7–10 inclusive |

**Validation rules**:
- V-W1: contains only characters A–Z after normalization (FR-013)
- V-W2: game-level words have length 7–10 (FR-001, FR-014)

## Enum: Language

**Library**: `liboxymot-dict` (`src/dict/language.vala`)

| Value | Dictionary resource | Default rule |
|-------|--------------------|--------------|
| `FR` | `/org/oxymot/dictionaries/fr.txt` | OS locale `fr*` (FR-007) |
| `EN` | `/org/oxymot/dictionaries/en.txt` | OS locale `en*`, or **fallback for any other locale** (FR-007) |

## Enum: LetterState

**Library**: `liboxymot-core` (`src/core/scoring.vala`)

| Value | UI color | Meaning (FR-004) |
|-------|----------|------------------|
| `CORRECT_POSITION` | green | Letter in target at same position |
| `WRONG_POSITION` | orange | Letter in target at different position |
| `ABSENT` | red | Letter not in target (or surplus occurrence, FR-015) |

## Entity: Guess

**Library**: `liboxymot-core`
**Represents**: One player submission within a round.

| Field | Type | Rules |
|-------|------|-------|
| `word` | `Word` | Normalized; must pass V-W1 and V-W2 |
| `evaluations` | `LetterState[]` | One per letter, produced by the scoring algorithm (FR-004, FR-015) |
| `attempt_index` | `int` | 1-based index of the attempt this guess consumes (1–8) |

**Validation rules** (checked **before** a guess is accepted; failures consume no attempt):
- V-G1: length matches the round's word length, else rejected (FR-014)
- V-G2: word exists in the active language's dictionary, else rejected (FR-011)

## Entity: Round

**Library**: `liboxymot-core` (`src/core/round.vala`)
**Represents**: One play session.

| Field | Type | Rules |
|-------|------|-------|
| `target` | `Word` | Random pick from active language + length (FR-010) |
| `word_length` | `int` | 7–10 (FR-001) |
| `max_attempts` | `int` | Constant **8** (FR-005) |
| `attempts_used` | `int` | 0–8; incremented only by accepted guesses |
| `status` | `RoundStatus` enum | See state machine below |
| `guesses` | `Guess[]` | Ordered, oldest first; max 8 entries |

### Enum: RoundStatus

`IN_PROGRESS` · `WON` · `LOST`

### State transitions

| From | Event | To | Guard / effect |
|------|-------|-----|----------------|
| — | `new_round(language, length)` | `IN_PROGRESS` | Target picked randomly (FR-010); `attempts_used = 0`; `guesses = []` |
| `IN_PROGRESS` | `submit_guess(word)` — invalid (V-G1 or V-G2 fails) | `IN_PROGRESS` | Rejection message emitted; **no attempt consumed** (FR-011, FR-014) |
| `IN_PROGRESS` | `submit_guess(word)` — valid, word ≠ target, attempts remain | `IN_PROGRESS` | Guess appended; `attempts_used++` |
| `IN_PROGRESS` | `submit_guess(word)` — valid, word == target | `WON` | Guess appended; `attempts_used++` (FR-006) |
| `IN_PROGRESS` | `submit_guess(word)` — valid, word ≠ target, `attempts_used` reaches 8 | `LOST` | Target revealed (FR-006) |
| `WON` / `LOST` | `new_round(...)` | `IN_PROGRESS` | Replay without restarting the app (FR-012) |
| any | `submit_guess` when status ≠ `IN_PROGRESS` | (rejected) | No state change; logged |

**Observability** (constitution V): structured log events on `new_round` (language, length), on each accepted guess (attempt index), and on `WON`/`LOST` transitions. No player-identifiable data is logged.

## Entity: Dictionary

**Library**: `liboxymot-dict` (`src/dict/dictionary.vala`)
**Represents**: The bundled word list for one language.

| Field | Type | Rules |
|-------|------|-------|
| `language` | `Language` | FR or EN |
| `format_version` | `int` | Constant **1** (see `contracts/dictionary-format.md`) |
| `words_by_length` | `Map<int, string[]>` | Keys 7–10; each list sorted, duplicate-free, normalized |
| `lookup_set` | `HashTable<string>` | All words, O(1) average membership test (FR-011) |

**Loading rules**:
- V-D1: loaded from GResource at startup; load failure is fatal with a structured error log
- V-D2: every word normalized with the same function as player input (research R-04) so comparison is consistent
- V-D3: `pick_target(length)` selects uniformly at random from `words_by_length[length]` (FR-010); empty list → error (no round can start)

## Entity: Settings

**Library**: UI layer (`src/ui/`), persisted via GSettings — see `contracts/settings.md`
**Represents**: Player preferences.

| Field | Type | Rules |
|-------|------|-------|
| `language` | `Language` | Default from OS locale with English fallback (FR-007); changeable **only on the starting page** (FR-008) |
| `word_length` | `int` | 7–10; default **7**; changeable only on the starting page |

---

## Entity relationships

```text
Settings ──configures──> Round ──contains──> Guess[0..8] ──evaluated against──> Word (target)
   │                        │                     │
   │                        └──target──> Word     └──evaluations: LetterState[]
   │
   └──selects──> Dictionary (per Language) ──validates──> Guess.word
                                          └──provides──> Round.target
```

- A `Round` has exactly one `target` `Word` and up to 8 `Guess` entries.
- A `Guess` is valid only if its `word` passes length (V-G1) and dictionary (V-G2) checks against the round's configuration.
- `Settings` is read at round creation; mid-round changes are impossible by construction (FR-008).
