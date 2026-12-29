# Contract: User Interface (GUI)

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Implements**: FR-001…FR-008, FR-012; user stories 1–3 from [spec.md](../spec.md).

The GTK 4 / libadwaita app is a **thin renderer** of `liboxymot-core` / `liboxymot-dict` state (constitution I). It contains no scoring, validation, or selection logic.

## Screens

### 1. StartingPage

Shown at launch and between rounds.

| Element | Behavior | Requirement |
|---------|----------|-------------|
| Language selector | Two options: **Français**, **English**. Default from OS locale with English fallback. Persisted via GSettings on change. | FR-007, FR-008, FR-009 |
| Word-length selector | Integer choice **7–10**, default 7. Persisted via GSettings on change. | FR-001 |
| Play button | Starts a new round with current settings → navigates to GamePage. | FR-010 |

The starting page is the **only** place settings can be changed (FR-008).

### 2. GamePage

Shown during a round.

| Element | Behavior | Requirement |
|---------|----------|-------------|
| Grid | **8 rows × N columns** (N = selected word length). Row *i* holds guess *i*. Empty cells until filled. | FR-002, FR-005 |
| Current input row | Highlights the active row; shows letters as typed (uppercase). | FR-003 |
| Keyboard input | Physical keyboard: **A–Z only** (other keys ignored); **Enter** validates; **Backspace** deletes last letter. | FR-003, FR-013 |
| Letter feedback | After validation, each cell colored: **green** = correct position, **orange** = wrong position, **red** = absent. Letters remain visible (color is not the sole information carrier). | FR-004, FR-015 |
| Message area | Shows rejection reasons: `wrong length`, `not in dictionary`. Rejected guesses leave the grid unchanged. | FR-011, FR-014 |
| Attempts indicator | Text `Attempt X/8`, updated after each accepted guess. | FR-005 |
| Language/settings | **Not accessible** during a round. | FR-008 |

### 3. EndRoundDialog

Shown when a round ends.

| Scenario | Content | Requirement |
|----------|---------|-------------|
| Win | Congratulations message + number of attempts used. | FR-006 |
| Loss | Target word **revealed** + attempts exhausted message. | FR-006 |
| Both | Buttons: **Play again** (new round, same settings → GamePage) and **Back to start** (→ StartingPage). | FR-012 |

## Navigation flow

```text
StartingPage ──Play──> GamePage ──win/loss──> EndRoundDialog
     ▲                                             │
     └────────────── Back to start ────────────────┤
                            Play again ──> GamePage (new round)
```

## Visual conventions

- Colors follow the libadwaita palette with sufficient contrast in both light and dark themes: green (success), orange (warning), red (error).
- Grid cells are square-ish, letters centered, uppercase, monospace-ish alignment for readability.
- Window is resizable; grid scales with window size (libadwaita adaptive layout).

## UI validation targets (mapped to spec acceptance scenarios)

1. **US-1.1**: selecting length 7–10 on StartingPage then Play → GamePage grid has 8 rows × N columns.
2. **US-1.2**: typing a valid word + Enter → all letters colored per FR-004/FR-015.
3. **US-1.3**: guessing the target → EndRoundDialog win variant.
4. **US-1.4**: 8th failed attempt → EndRoundDialog loss variant with target revealed.
5. **US-1.5 / US-1.6**: invalid dictionary word or wrong length → message shown, grid unchanged, attempts counter unchanged.
6. **US-2.1**: first launch with OS locale `de_DE` → language defaults to **English**; with `fr_FR` → **Français**.
7. **US-2.4**: during a round, no settings control is reachable.
8. **US-3.1**: Play again → fresh grid, new target, same settings.
