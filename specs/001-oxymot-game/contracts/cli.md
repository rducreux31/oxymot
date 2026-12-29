> **WITHDRAWN CONTRACT — DO NOT IMPLEMENT, BUILD, OR RUN (2026-12-29).** The complete CLI was removed at the user's explicit request. This file is retained only as history; Oxymot is IHM-only under constitution 2.0.0.

# Contract: `oxymot-cli`

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Implements**: Constitution principle II (CLI Interface) — every library exposes functionality via CLI; text in/out protocol: args/stdin → stdout, errors → stderr; JSON + human-readable formats.

`oxymot-cli` is the headless test/debug interface for `liboxymot-core` and `liboxymot-dict`. It contains **no game rules of its own** — it only forwards to the libraries and formats their outputs.

## Global conventions

- **Input**: command-line arguments (words may also be piped via stdin, one per line, for `validate`).
- **Output**: results → **stdout**; errors and diagnostics → **stderr**.
- **Formats**: `--format text` (default, human-readable) or `--format json` (machine-readable). Global option, accepted by every command.
- **Word arguments**: case-insensitive; accented input is normalized (FR-013) before processing.
- **Exit codes**:

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Usage error (bad arguments, mismatched lengths, invalid characters) |
| 2 | Word not found in dictionary |
| 3 | Word length does not match the required length |
| 4 | No words available for the requested language/length |
| 5 | Dictionary failed to load (fatal) |

---

## Command: `evaluate`

Evaluate a guess against a target word using the scoring algorithm (FR-004, FR-015). Library-level tool: words may be any equal length (1–10); dictionary membership is **not** checked.

```text
oxymot-cli evaluate --target WORD --guess WORD [--format text|json]
```

**Errors**: exit 1 if lengths differ or characters are invalid (after normalization).

**Text output** (stdout): one line per letter, `LETTER:STATE`, then a summary line:

```text
T:WRONG_POSITION
A:CORRECT_POSITION
B:WRONG_POSITION
U:ABSENT
L:WRONG_POSITION
A:WRONG_POSITION
R:ABSENT
result: 1 correct, 4 misplaced, 2 absent
```

**JSON output** (stdout):

```json
{
  "target": "BALLAST",
  "guess": "TABULAR",
  "evaluations": [
    {"position": 0, "letter": "T", "state": "wrong_position"},
    {"position": 1, "letter": "A", "state": "correct_position"},
    {"position": 2, "letter": "B", "state": "wrong_position"},
    {"position": 3, "letter": "U", "state": "absent"},
    {"position": 4, "letter": "L", "state": "wrong_position"},
    {"position": 5, "letter": "A", "state": "wrong_position"},
    {"position": 6, "letter": "R", "state": "absent"}
  ]
}
```

State values: `correct_position` (green), `wrong_position` (orange), `absent` (red).

---

## Command: `validate`

Validate a word against game rules: character set, length, and dictionary membership (FR-011, FR-013, FR-014).

```text
oxymot-cli validate --lang fr|en --word WORD --length N [--format text|json]
oxymot-cli validate --lang fr|en --length N --stdin   # one word per line
```

- `--length N`: required word length, 7–10 (FR-001).
- Normalization is applied before all checks (FR-013).

**Exit codes**: 0 = valid; 2 = not in dictionary; 3 = wrong length; 1 = invalid characters/usage; 5 = dictionary load failure.

**Text output**: `valid` or `invalid: <reason>` (reasons: `wrong_length`, `not_in_dictionary`, `invalid_characters`).

**JSON output**:

```json
{"word": "ELEPHANT", "normalized": true, "length": 8, "valid": true, "reason": null}
```

---

## Command: `pick`

Select a random target word (FR-010).

```text
oxymot-cli pick --lang fr|en --length N [--format text|json]
```

- `--length N`: 7–10.
- Uniform random selection from the language's words of length N.

**Exit codes**: 0 = success; 4 = no words available for that language/length; 5 = dictionary load failure; 1 = usage error.

**Text output**: the word alone on stdout, e.g. `ELEPHANT`.
**JSON output**: `{"language": "en", "length": 8, "word": "ELEPHANT"}`.

---

## Command: `version`

```text
oxymot-cli version
```

Prints the application version in MAJOR.MINOR.BUILD format (constitution VI), e.g. `0.1.0`.

---

## Integration test targets (constitution IV)

1. `evaluate` output matches the two-pass scoring rule on a fixed vector set, including repeated-letter cases (FR-015).
2. `validate` exit codes match the table above for each failure mode.
3. `pick` returns only words present in the corresponding dictionary file and of the requested length.
4. JSON output parses and matches the schemas shown above.
