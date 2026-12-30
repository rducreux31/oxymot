# Contract: UI (extended)

**Date**: 2026-12-30
**Feature**: `008-difficulty-modes`
**Implements**: FR-001, FR-002, FR-004, FR-012; research R-08.
**Extends**: `specs/001-oxymot-game/contracts/ui.md` (all existing flows unchanged).

## Starting page — difficulty selector (new)

- A difficulty control (Easy / Medium / Hard, labels localized per active language) is added next to the existing language and word-length controls.
- The current value reflects the persisted `difficulty` setting (default Medium).
- Changing it takes effect on the **next** round; like language and word length, the control is **not available while a round is in progress** (FR-004) — the starting page is only reachable between rounds, so the lock is structural.
- The selector is keyboard-accessible and screen-reader labelled, per the existing UI contract.

## Game page

- No new controls. The round is constructed with the captured difficulty; the UI passes it through and displays nothing new during play (definitions are never shown mid-round — they would leak hints about the target word).

## End-round dialog — definition display (new, FR-012)

| Round outcome | Target word | Definition |
|---------------|-------------|------------|
| Win | shown (existing) | **shown** (new) |
| Loss | revealed (existing) | **shown** (new) |
| Abandoned | never revealed (existing FR-011 of spec 001) | **never shown** — it would identify the hidden word |

- The definition is displayed in the active language, in its original script (accents preserved), below the target word.
- No definition text ever appears in logs (FR-013).

## Manual validation (temporary IHM-test exception)

Automated IHM tests remain deferred (constitution III exception, 2026-12-29). The scenarios in [quickstart.md](../quickstart.md) §Manual IHM validation are REQUIRED manual checks for rendering and navigation; they must not be claimed as performed unless actually executed.
