> **Historical notice — CLI withdrawn (2026-12-29):** CLI decisions below are superseded by constitution 2.0.0 and must not be implemented. Oxymot is IHM-only.

# Research: Quit Game Anytime & Abandon Current Round

**Date**: 2026-12-29
**Feature**: `002-quit-abandon-game`
**Purpose**: Resolve all technical unknowns from the spec and Technical Context before design (Phase 0). Builds on feature 001 research — stack, testing, and packaging decisions are unchanged and not repeated here.

---

## R-01: Application quit mechanism (FR-004, FR-005)

- **Decision**: Unify all quit paths on `Gtk.Window.close()`. The Quit controls on every screen call `window.close()`; the application intercepts the window's `close-request` signal in `OxymotApplication` (`src/ui/main.vala`) and, when a round is in progress, presents a confirmation dialog — returning `true` (stop the close) until the player confirms, then allows the close. The window close button (X) flows through the exact same path.
- **Rationale**: A single choke point guarantees FR-005 equivalence (window close ≡ Quit control) and FR-010 (same confirmation rule) **by construction** rather than by duplicated logic. `Gtk.Application.quit()` would bypass the window `close-request` signal and force separate confirmation logic per call site.
- **Alternatives considered**:
  - **`Application.quit()` everywhere**: rejected — bypasses `close-request`; the window X button would need its own handler anyway, duplicating the confirmation rule.
  - **Per-page quit logic**: rejected — three copies of the same rule, drift risk.

## R-02: Confirmation dialog component (FR-010)

- **Decision**: Reuse **`Adw.AlertDialog`** (libadwaita 1), the same component as the existing `EndRoundDialog`, wrapped in a small reusable `ConfirmDialog` class (`src/ui/confirm-dialog.vala`): heading + body explaining the loss of the in-progress round; responses **Cancel** (default; `set_close_response("cancel")` so Escape/dialog-close cancels) and the destructive action (**Quit** / **Abandon**) with `Adw.ResponseAppearance.DESTRUCTIVE`.
- **Rationale**: Consistent with GNOME HIG destructive-action confirmation; matches the codebase's existing dialog pattern; destructive appearance signals progress loss; cancel-by-default prevents accidental confirmation.
- **Alternatives considered**:
  - **`Gtk.MessageDialog`**: rejected — deprecated in GTK 4 in favor of `Adw.AlertDialog`.
  - **Custom `Gtk.Window` dialog**: rejected — reinvents a standard component (YAGNI).

## R-03: Quit/Abandon control placement (FR-001, FR-002, FR-003, FR-006)

- **Decision**: Page-level controls, consistent with the existing UI (which has no header bar): **StartingPage** gains a Quit button next to Play; **GamePage** gains a button row under the grid with **Abandon** and **Quit**; **EndRoundDialog** gains a third response **Quit** alongside Play again / Back to start. GamePage emits `quit_requested` / `abandon_requested` signals; `OxymotApplication` (which owns the window and keeps a reference to the current `Round`) presents the confirmations and performs navigation/close — the pages stay thin renderers.
- **Rationale**: Minimal change to the existing page-based navigation (`window.set_content(page)`); no window-chrome refactor; the signal pattern mirrors the existing `round_ended` / `play_again` / `back_to_start` signals.
- **Alternatives considered**:
  - **Header bar + hamburger menu (GNOME app-menu pattern)**: rejected for this feature — introduces `Adw.ToolbarView`/header-bar chrome the app does not have; a larger refactor than the requested scope (YAGNI). Can be revisited when the app grows more app-level actions.
  - **Keyboard shortcuts only (e.g. Ctrl+Q)**: rejected — the spec requires *visible* controls (SC-002, SC-004 usability); shortcuts may be added later as accelerators, not as a replacement.

## R-04: Core abandon API (FR-007, FR-009, FR-011)

- **Decision**: Add **`RoundStatus.ABANDONED`** and **`Round.abandon()`** to `liboxymot-core`. `abandon()` is a no-op returning `false` when the round is not `IN_PROGRESS`; otherwise it sets `status = ABANDONED`, leaves `attempts_used` and `guesses` untouched, emits the structured `round_end` log with status `ABANDONED`, and returns `true`. The target word is **not** exposed by any new API and remains hidden (FR-011). `submit_guess()` after abandon is rejected through the existing `RejectReason.ROUND_ENDED` path (the status ≠ IN_PROGRESS guard already exists).
- **Rationale**: Keeps the state machine in the GTK-free library (constitution I) with a single guarded transition; distinguishes abandon from loss (user-confirmed: not a loss, word hidden); reuses the existing round-ended rejection path instead of adding new ones.
- **Alternatives considered**:
  - **Map abandon to `LOST`**: rejected — the user explicitly confirmed abandon is neither win nor loss and must not reveal the word; overloading `LOST` would also trigger the loss word-reveal UI.
  - **UI-only abandon (discard the Round object without a core transition)**: rejected — puts game state logic in the UI (violates constitution I) and loses the structured `round_end` observability event.

## R-05: CLI exposure of the round lifecycle (constitution II)

- **Decision**: Add a **`oxymot-cli round`** command: `oxymot-cli round --lang fr|en --length N [--guess WORD]... [--abandon] [--format text|json]`. It creates a round (random target), applies each `--guess` in order, then applies `--abandon` if present, and prints per-guess outcomes plus the final `status` and `attempts_used`. The target word is never printed (same privacy rule as logging).
- **Rationale**: Constitution II requires library functionality to be exercisable via CLI; the abandon transition is new core functionality and needs a headless end-to-end validation path (constitution IV) usable from quickstart scenarios and packaging smoke tests. A scripted (non-interactive) command fits the existing CLI style (args → stdout, errors → stderr).
- **Alternatives considered**:
  - **Vala integration tests only, no CLI change**: rejected — constitution II exposure would be missing for the new core capability; CLI scenarios also give packagers a sandbox-friendly smoke test.
  - **Interactive round REPL on stdin**: rejected — overkill for validation needs (YAGNI); scripted args cover all spec scenarios.

## R-06: Observability for quit/abandon (constitution V)

- **Decision**: Two structured events: (1) `round_end` is now also emitted with `STATUS="ABANDONED"` from `Round.abandon()` (same fields as win/loss: `STATUS`, `ATTEMPTS_USED`); (2) new **`app_quit`** event emitted by `OxymotApplication` on every application exit, with field `ROUND_ACTIVE` (true when a round was in progress at exit). No target word, no guesses, no player data in either event.
- **Rationale**: Makes quit/abandon auditable with the existing journald-style structured logging; `ROUND_ACTIVE` distinguishes a deliberate mid-round exit from a clean exit without logging anything sensitive.
- **Alternatives considered**:
  - **Log abandon only, nothing on quit**: rejected — mid-round quits would be invisible in logs, weakening debuggability (constitution V).
  - **Log the target word on abandon for debugging**: rejected — violates the established privacy rule (never log the target).

## R-07: Version bump (constitution VI)

- **Decision**: **MINOR bump: 0.1.0 → 0.2.0** in root `meson.build`, the `VERSION` constant in `src/cli/main.vala`, and `packaging/snap/snapcraft.yaml` (which hardcodes `version: '0.1.0'`).
- **Rationale**: All changes are additive — new enum value, new method, new CLI command, new UI controls; no existing command, contract, or behavior is modified or removed. MAJOR.MINOR.BUILD semantics: new backward-compatible functionality = MINOR.
- **Alternatives considered**:
  - **MAJOR bump**: rejected — no breaking change exists (adding `ABANDONED` to `RoundStatus` does not alter existing transitions or outputs).
  - **BUILD bump only**: rejected — this is a feature, not a fix.

## R-08: Mid-round quit persistence (spec assumption)

- **Decision**: **No session persistence.** Quitting mid-round (confirmed) discards the round; the next launch shows the starting page. No new GSettings keys, no state files.
- **Rationale**: Recorded as an assumption in the spec; save/restore would add schema, serialization, and restore-UI scope for an unrequested capability (YAGNI, constitution VII). The confirmation dialog (R-02) already protects against accidental loss.
- **Alternatives considered**:
  - **Persist round state on quit and offer "Resume" on launch**: rejected — unrequested scope; contradicts the spec assumption; can be proposed as a future feature if players ask for it.

---

**Result**: all Technical Context unknowns resolved (stack inherited from feature 001; R-01…R-08 settle the new design questions). No NEEDS CLARIFICATION items remain. Ready for Phase 1 design.
