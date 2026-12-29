# Contract: User Interface (GUI) — Quit & Abandon deltas

**Date**: 2026-12-29
**Feature**: `002-quit-abandon-game`
**Implements**: FR-001…FR-011; user stories 1–2 from [spec.md](../spec.md).
**Baseline**: [feature 001 UI contract](../../001-oxymot-game/contracts/ui.md) — all screens, elements, and behaviors not mentioned here are unchanged. The GTK 4 / libadwaita app remains a **thin renderer** of `liboxymot-core` state (constitution I): pages emit request signals; `OxymotApplication` owns navigation, dialogs, and the window.

## Screen deltas

### 1. StartingPage — add Quit control (FR-001)

| Element | Behavior | Requirement |
|---------|----------|-------------|
| Quit button | Visible next to the Play button. Activating it exits the application **immediately, without confirmation** (no round can be in progress on this screen). Emits `quit_requested` → `OxymotApplication` calls `window.close()`. | FR-001, FR-004, FR-010 |

### 2. GamePage — add Abandon + Quit controls (FR-002, FR-006)

| Element | Behavior | Requirement |
|---------|----------|-------------|
| Abandon button | Visible in a button row under the grid, **only while the round is IN_PROGRESS**. Emits `abandon_requested`; `OxymotApplication` shows the Abandon `ConfirmDialog` (below). On confirm: `Round.abandon()` → StartingPage. On cancel: nothing changes. | FR-006, FR-007, FR-008, FR-010 |
| Quit button | Visible in the same button row. Emits `quit_requested` → `window.close()`; the window `close-request` handler applies the mid-round confirmation rule (below). | FR-002, FR-004, FR-010 |
| Grid / input / attempts | Unchanged. Opening or cancelling a confirmation dialog leaves the grid, the current input, and the attempts counter untouched. | FR-010 |

### 3. EndRoundDialog — add Quit response (FR-003)

| Element | Behavior | Requirement |
|---------|----------|-------------|
| Quit response | Third response alongside **Play again** and **Back to start**. Activating it exits the application **immediately, without confirmation** (the round has ended). | FR-003, FR-004, FR-010 |
| Abandon control | **Not present** — the round is already over. | FR-009 |

## New component: ConfirmDialog (FR-010)

Reusable `Adw.AlertDialog` (`src/ui/confirm-dialog.vala`), presented by `OxymotApplication` over the main window:

| Property | Quit mid-round variant | Abandon variant |
|----------|------------------------|-----------------|
| Heading | "Quit Oxymot?" | "Abandon round?" |
| Body | Explains the in-progress round will be lost | Explains the current round will end without win or loss |
| Responses | **Cancel** (default) · **Quit** (`DESTRUCTIVE` appearance) | **Cancel** (default) · **Abandon** (`DESTRUCTIVE` appearance) |
| Close response | `cancel` (Escape / dialog close = cancel) | `cancel` |
| On confirm | Application exits | `Round.abandon()` → StartingPage |
| On cancel | Nothing changes; the round continues | Nothing changes; the round continues |

## Window close (FR-005)

The window's `close-request` signal is handled in `OxymotApplication`:

| Situation | Behavior |
|-----------|----------|
| No round in progress (starting page, end-of-round dialog) | Close proceeds immediately — equivalent to the Quit control |
| Round in progress | Close is intercepted; the Quit mid-round `ConfirmDialog` is shown. Confirm → close proceeds; cancel → close is stopped, the round continues |

This makes the window close button **equivalent to the Quit control on every screen**, including the confirmation rule (FR-005, FR-010). Every application exit emits the structured `app_quit` log event (see [data-model.md](../data-model.md) → Observability).

## Navigation flow (updated)

```text
StartingPage ──Play──> GamePage ──win/loss──> EndRoundDialog
     ▲                    │   │                   │  │
     │                    │   │                   │  ├──Play again──> GamePage (new round)
     │                    │   │                   │  ├──Back to start──> StartingPage
     │                    │   │                   │  └──Quit (immediate)──> APP EXIT
     │                    │   │
     │                    │   ├──Abandon──> ConfirmDialog ──cancel──> GamePage (unchanged)
     │                    │   │               └────confirm──> StartingPage
     │                    │   │                        (round ABANDONED, target hidden)
     │                    │   │
     │                    │   └──Quit / window X (mid-round)──> ConfirmDialog
     │                    │                      ├──cancel──> GamePage (unchanged)
     │                    │                      └──confirm──> APP EXIT
     │                    │
     ├──Quit (immediate)──┴──────────────────────────────────> APP EXIT
     │
     └──────────────────── Back to start (from EndRoundDialog, above)
```

## UI validation targets (mapped to spec acceptance scenarios)

1. **US-1.1**: StartingPage Quit → app exits; no dialog appears.
2. **US-1.2**: mid-round Quit → ConfirmDialog appears; cancel → round continues unchanged (grid, input, attempts intact); confirm → app exits.
3. **US-1.3**: EndRoundDialog Quit response → app exits; no dialog.
4. **US-1.4**: window X mid-round → same ConfirmDialog as US-1.2; on the starting page / end-of-round dialog → immediate exit.
5. **US-2.1**: mid-round Abandon → ConfirmDialog; cancel → round continues unchanged; confirm → StartingPage shown.
6. **US-2.2**: after abandon, Play → fresh grid, new target, current settings.
7. **US-2.3**: after abandon, the target word appears nowhere (no dialog, no message, no log).
8. **US-2.4**: on EndRoundDialog, no Abandon control exists.
