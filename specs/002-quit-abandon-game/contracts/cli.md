> **WITHDRAWN CONTRACT — DO NOT IMPLEMENT, BUILD, OR RUN (2026-12-29).** The complete CLI was removed at the user's explicit request. This file is retained only as history; Oxymot is IHM-only under constitution 2.0.0.

# Contract: `oxymot-cli` — `round` command (quit & abandon delta)

**Date**: 2026-12-29
**Feature**: `002-quit-abandon-game`
**Implements**: Constitution principle II for the new `Round.abandon()` capability (FR-007, FR-009); research R-05.
**Baseline**: [feature 001 CLI contract](../../001-oxymot-game/contracts/cli.md) — `evaluate`, `validate`, `pick`, `version`, and all global conventions (`--format text|json`, args → stdout, errors → stderr, normalization, exit codes 0/1/2/3/4/5) are unchanged.

---

## Command: `round`

Drive a scripted round headlessly: create a round with a random target, submit zero or more guesses in order, then optionally abandon. Reports per-guess outcomes and the final round status. This is the headless validation path for the round state machine, including the new `ABANDONED` status (constitution IV integration target).

```text
oxymot-cli round --lang fr|en --length N [--guess WORD]... [--abandon] [--format text|json]
```

- `--lang fr|en` (required): active language dictionary.
- `--length N` (required): word length 7–10 (feature 001, FR-001).
- `--guess WORD` (repeatable, optional): submitted in command-line order; each is normalized (FR-013) and validated (V-G1 length, V-G2 dictionary) exactly like interactive play; rejections consume no attempt. A guess with invalid characters is reported as a **rejected guess** (reason `invalid_characters`), not a usage error.
- `--abandon` (optional flag): applied **after** all `--guess` options; calls `Round.abandon()`. If the round has already ended (win/loss), the abandon is reported as rejected (`round_not_in_progress`) — the FR-009 guard.
- The **target word is never printed** on stdout or stderr (same privacy rule as structured logging).

**Exit codes**:

| Code | Meaning |
|------|---------|
| 0 | The scripted sequence executed (any final status, including rejected guesses) |
| 1 | Usage error (missing/invalid `--lang`, `--length` missing, not a number, or outside 7–10, malformed options) |
| 4 | No target available for the requested language/length |
| 5 | Dictionary failed to load (fatal) |

**Text output** (stdout): one line per guess, then the abandon line (only when `--abandon` is passed), then the summary:

```text
guess 1 (ABRICOT): accepted
guess 2 (ZZZ): rejected (wrong_length)
guess 3 (BALLAST): accepted
abandon: accepted
status: ABANDONED
attempts: 2/8
```

**JSON output** (stdout):

```json
{
  "language": "fr",
  "length": 7,
  "guesses": [
    {"index": 1, "word": "ABRICOT", "accepted": true, "reason": null},
    {"index": 2, "word": "ZZZ", "accepted": false, "reason": "wrong_length"},
    {"index": 3, "word": "BALLAST", "accepted": true, "reason": null}
  ],
  "abandon": {"requested": true, "accepted": true},
  "status": "ABANDONED",
  "attempts_used": 2
}
```

- `status` values: `IN_PROGRESS`, `WON`, `LOST`, `ABANDONED`.
- `reason` values: `wrong_length`, `not_in_dictionary`, `invalid_characters`, `round_ended`.
- `abandon` is `{"requested": false}` when the flag is absent; when requested but refused (round already ended): `{"requested": true, "accepted": false, "reason": "round_not_in_progress"}`.

---

## Integration test targets (constitution IV)

1. `round --lang fr --length 7` with no guesses → `status: IN_PROGRESS`, `attempts: 0/8`, exit 0.
2. `round` with valid guesses then `--abandon` → `status: ABANDONED`; `attempts_used` equals the number of accepted guesses; JSON parses and matches the schema above.
3. `round` with invalid guesses (wrong length / not in dictionary / invalid characters) → each guess reported rejected with the right reason; attempts unchanged; exit 0.
4. `round` with 8 valid guesses then `--abandon` → the round ends `WON` or `LOST` before the abandon is applied; abandon reported rejected (`round_not_in_progress`); final status is never `ABANDONED` — demonstrates the FR-009 guard end-to-end.
5. The target word never appears in stdout/stderr for any invocation.
6. Existing commands (`evaluate`, `validate`, `pick`, `version`) behave exactly as in the feature 001 contract (regression).
