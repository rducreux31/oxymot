# Data Model: Quit Game Anytime & Abandon Current Round

**Date**: 2026-12-29
**Feature**: `002-quit-abandon-game`
**Source**: Entities extracted from [spec.md](./spec.md) → Key Entities; validation rules from FR-001…FR-011.
**Baseline**: [feature 001 data model](../001-oxymot-game/data-model.md) — **delta document**: every entity, enum, and rule not mentioned here is unchanged.

All game logic lives in the GTK-free `liboxymot-core` per constitution principle I. The UI only renders state and forwards requests.

---

## Enum: RoundStatus (extended)

**Library**: `liboxymot-core` (`src/core/round.vala`)

`IN_PROGRESS` · `WON` · `LOST` · **`ABANDONED`** (new)

| Value | Meaning | Target word revealed? |
|-------|---------|----------------------|
| `IN_PROGRESS` | Round actively being played | No |
| `WON` | Player guessed the target within 8 attempts | n/a (found) |
| `LOST` | Attempts exhausted | **Yes** (feature 001, FR-006) |
| `ABANDONED` | Player ended the round by decision (FR-007) | **No** (FR-011, user-confirmed) |

## Entity: Round (extended)

**Library**: `liboxymot-core` (`src/core/round.vala`)

All feature-001 fields are unchanged (`target`, `word_length`, `max_attempts`, `attempts_used`, `status`, `guesses`). New method:

| Member | Signature | Rules |
|--------|-----------|-------|
| `abandon()` | `bool abandon()` | **Guard**: only from `IN_PROGRESS`, otherwise no-op returning `false` (FR-009). **Effect**: `status = ABANDONED`; `attempts_used` and `guesses` unchanged; structured `round_end` log emitted with status `ABANDONED`; returns `true`. The target word is not exposed by any new API (FR-011). |

### State transitions (additions to the feature 001 table)

| From | Event | To | Guard / effect |
|------|-------|-----|----------------|
| `IN_PROGRESS` | `abandon()` | `ABANDONED` | Player-confirmed abandon (FR-007, FR-010); no attempt consumed; target kept hidden (FR-011); `round_end` logged |
| `WON` / `LOST` / `ABANDONED` | `abandon()` | (no-op) | Returns `false`; no state change (FR-009) |
| `ABANDONED` | `submit_guess(word)` | (rejected) | Existing guard: status ≠ `IN_PROGRESS` → `RejectReason.ROUND_ENDED`; no attempt consumed |
| `ABANDONED` | `new_round(...)` | `IN_PROGRESS` | New round started from the starting page after abandon (FR-008; US-2.2) |

### Observability (constitution V)

- `round_end` structured event: emitted on `WON` / `LOST` (feature 001) and now on `ABANDONED`; fields `STATUS`, `ATTEMPTS_USED`.
- New `app_quit` structured event, emitted by the UI layer (`OxymotApplication`) on every application exit: field `ROUND_ACTIVE` (bool) — true when a round was in progress at exit.
- **Privacy**: the target word and the player's guesses are never logged, including on abandon (unchanged rule, extended to the new events).

## UI-layer state (no new game entities)

- `OxymotApplication` keeps a reference to the current `Round` (created in `start_round`) to evaluate the quit-confirmation rule (`status == IN_PROGRESS`) in the window `close-request` handler. This is navigation state, not game state; nothing is persisted (research R-08).
- `ConfirmDialog` (`src/ui/confirm-dialog.vala`) is a stateless UI component: it presents a question and returns the player's choice; it holds no round data.

## Entity relationships (additions)

```text
OxymotApplication ──owns──> current Round ──abandon()──> RoundStatus.ABANDONED
       │                          │
       │                          └──submit_guess() rejected when status ≠ IN_PROGRESS
       │
       ├──close-request──> ConfirmDialog (if round IN_PROGRESS) ──> window close / APP EXIT
       │                            └──────────────cancel──────────> round continues
       │
       └──abandon_requested──> ConfirmDialog ──confirm──> Round.abandon() ──> StartingPage
                                       └─────cancel─────> round continues
```

- A `Round` still has exactly one `target` `Word` and up to 8 `Guess` entries; abandon adds no fields and consumes no attempt.
- `Settings` is untouched: after an abandon, language and word length are changeable on the starting page exactly as after any ended round (spec edge case).
