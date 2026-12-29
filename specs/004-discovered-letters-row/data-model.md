# Data Model: Persistent Discovered-Letters Row

## Round

Existing fields remain unchanged (`target`, `word_length`, `language`, `attempts_used`, `status`, `help_enabled`, `help_position`, `guesses`). **No new stored field is added.**

### Derived value: discovered positions

`is_discovered(position)` is a public read-only query on `Round`:

```text
is_discovered(p) = (p in [0, word_length - 1])
                   && (  exists an accepted guess g with g.evaluations[p] == CORRECT_POSITION
                      || p == help_position (when help_position >= 0) )
```

- Out-of-range positions return `false`.
- Orange (`WRONG_POSITION`) and red (`ABSENT`) evaluations never mark a position as discovered.
- The discovered set is **monotonic** within a round: once `is_discovered(p)` is true, it stays true until the round ends (accepted guesses are append-only and `help_position` is set at most once).
- The letter displayed at a discovered position is the target letter at that position; at a green position it is identical to the player's guessed letter.

### Refactor: `correctly_placed_count()`

`correctly_placed_count()` is re-implemented as the count of positions `p` in `[0, word_length - 1]` where `is_discovered(p)` holds. Its observable behavior is unchanged (spec 003 FR-006/FR-007 thresholds still apply); the refactor removes the duplicated private union array so the count and the displayed row share one rule.

### Help eligibility (unchanged semantics)

`maybe_reveal_help()` keeps selecting the leftmost position not green in any accepted guess, using the private guess-based helper. It early-returns when `help_position != -1`, so the help position never competes with a player-discovered position for the same cell.

## Guess / LetterState

Unchanged. Accepted guesses retain their evaluations; rejected guesses are not appended, consume no attempt, and leave the discovered set unchanged.

## Discovery row (UI state)

| Field | Type | Constraint |
|---|---|---|
| Cell count | Integer | Exactly `word_length`, aligned with grid columns |
| Visibility | Boolean | Always `true` while the game page is shown |
| Cell content | Letter or empty | Target letter when `is_discovered(col)`, empty otherwise |
| Cell style | CSS class | Existing `correct` class on discovered cells; uniform for player-found and help letters |
| Editability | — | None: non-focusable labels; keyboard input routes only to the current guess row |

## State transitions

No new round state transitions. Discovery is a derived view over existing transitions:

```text
IN_PROGRESS -- accepted guess with green at p --> is_discovered(p) = true (persists)
IN_PROGRESS -- rejected guess --> discovered set unchanged
IN_PROGRESS -- help trigger --> is_discovered(help_position) = true (union)
IN_PROGRESS -- winning guess --> all positions discovered (round WON)
IN_PROGRESS -- final non-winning guess --> LOST; discovered set frozen (full target
                                            reveal stays in EndRoundDialog only)
IN_PROGRESS -- abandon --> ABANDONED; discovered set frozen, target hidden
```

## Settings

Unchanged. This feature adds no preference and no schema key.
