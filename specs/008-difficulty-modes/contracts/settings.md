# Contract: Settings (extended)

**Date**: 2026-12-30
**Feature**: `008-difficulty-modes`
**Implements**: FR-001, FR-002, FR-004; research R-06.
**Extends**: `specs/001-oxymot-game/contracts/settings.md` (all existing keys unchanged).

## Schema

Schema id `org.oxymot`, path `/org/oxymot/` (file `data/org.oxymot.gschema.xml`). Existing keys `language`, `word-length`, `help-enabled` are unchanged.

## New key

```xml
<key name="difficulty" type="s">
  <choices>
    <choice value="easy"/>
    <choice value="medium"/>
    <choice value="hard"/>
  </choices>
  <default>"medium"</default>
  <summary>Difficulty level</summary>
  <description>Difficulty of target words: easy = most frequent words, medium = less frequent, hard = sustained/rare words of the active language (FR-003). Default medium. Locked while a round is in progress (FR-004).</description>
</key>
```

## Semantics

| Aspect | Contract |
|--------|----------|
| Persistence | Player choice persists across launches, like `language` and `word-length`. |
| Default | `"medium"` when never set (spec assumption); existing users keep working unchanged. |
| Mapping | `"easy"`/`"medium"`/`"hard"` ↔ `DifficultyLevel.EASY/MEDIUM/HARD`; an unknown stored string is an error, never a silent fallback. |
| Capture | The value is read once at round construction and immutable for that round. |
| Mid-round lock | Structural: the UI exposes no settings controls while a round is in progress (same pattern as `language`, FR-004). |
| Logging | The difficulty level name may appear in `log_round_start`; no other new logging (FR-013). |

## Test contract

- Amended `tests/unit/core/test_settings.vala`: default is `medium`; set/get round-trip for each level; invalid value rejected.
- Amended `tests/integration/test_settings.vala` / `test_settings_lock.vala`: difficulty cannot be changed mid-round; change applies to the next round.
