# Data Model: Optional Help Reveal

## Round

Existing fields remain unchanged. Add:

| Field | Type | Required | Constraint / validation |
|---|---|---|---|
| `help_enabled` | Boolean | Yes | Captured at construction; default `false`; read-only after construction |
| `help_position` | Integer | Yes | `-1` initially; otherwise a zero-based position in `[0, word_length - 1]`; set at most once |

### Construction variants

- Normal construction selects a target through the existing dictionary mechanism and accepts an optional help value defaulting to `false`.
- `Round.with_target` is a **test-only library constructor**. It accepts a deterministic target and optional help value, normalizes it like a guess, validates exact length and dictionary membership, and throws a round-construction error for invalid input. It is not exposed as a player interface.

### Derived values

`correctly_placed_count()` returns the number of distinct positions green in at least one accepted guess, unioned with `help_position` when it is non-negative. A position counts once even if green in several guesses or also revealed by help.

## Settings

| Field | Type | Default | Validation |
|---|---|---|---|
| `help_enabled` | Boolean | `false` | Persisted as `help-enabled`; reset with the other settings |

The settings facade remains mutable between rounds. A `Round` receives a Boolean snapshot and has no public setter for it.

## Help evaluation

Evaluated only after accepted-guess scoring and terminal win/loss transitions:

```text
help_enabled && status == IN_PROGRESS
&& attempts_used == MAX_ATTEMPTS - 3
&& help_position == -1
&& 2 * correctly_placed_count() < word_length
```

On success, set `help_position` to the leftmost position not green in any accepted guess and emit a metadata-only `help_revealed` log event.

## Guess

Unchanged: accepted guesses retain their evaluations. Rejected guesses are not appended and consume no attempt.

## State transitions

```text
IN_PROGRESS -- fifth accepted guess wins --> WON (no help)
IN_PROGRESS -- fifth accepted guess meets rule --> IN_PROGRESS + one help_position
IN_PROGRESS + help_position -- later guess --> same help_position
IN_PROGRESS -- final non-winning guess --> LOST
```

The attempts equality occurs only once; persistence tests must not claim that the full trigger condition can be met again later.
