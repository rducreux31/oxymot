# Quickstart Validation Guide: Default Difficulty Selected at Startup

**Date**: 2026-12-30
**Feature**: `011-default-difficulty-selection`

## Prerequisites

- Vala, Meson, GTK 4 development files installed (same as for features 001–010).
- GSettings schema compiled (the build does this; for manual runs from a build
  directory, ensure `data/org.oxymot.gschema.xml` is compiled and installed or
  point `GSETTINGS_SCHEMA_DIR` at it).

## Automated validation (non-IHM)

```bash
# Build everything
meson setup builddir --wipe   # or: meson setup builddir (first time)
meson compile -C builddir

# Unit tests — includes the new difficulty index-mapping helpers (TDD)
meson test -C builddir --suite unit

# Integration tests — difficulty flow, settings lock, settings
meson test -C builddir --suite integration

# Or everything
meson test -C builddir
```

Expected outcomes:
- `tests/unit/dict/test_difficulty.vala`: all pre-existing cases pass, plus new
  cases — index round-trip for EASY/MEDIUM/HARD; `difficulty_from_index`
  rejects `3` and `uint.MAX`; `resolve_selected_index` returns the current
  index when valid and the stored difficulty's index when current is invalid.
- `tests/unit/core/test_settings.vala`: difficulty default is `medium`;
  set/get round-trips pass (unchanged behavior).
- `tests/integration/test_difficulty_flow.vala` and
  `test_settings_lock.vala`: pass unchanged.

See [contracts/ui.md](./contracts/ui.md) for the exact helper contracts and
[data-model.md](./data-model.md) for the index mapping table.

## Manual IHM validation (REQUIRED — constitution III temporary exception)

Automated IHM tests are deferred (constitution amendment 2026-12-29). Execute
and record these scenarios manually; do not claim them as performed unless
actually executed.

1. **Fresh profile, first launch** — reset the app's settings
   (`gsettings reset-recursively org.oxymot` with the schema installed), launch
   Oxymot.
   - Expected: the difficulty selector shows **Medium** selected (localized
     label), never "None". (FR-001, FR-003; SC-001)
2. **Immediate play** — without touching the selector, click Play.
   - Expected: the round starts; the target word belongs to the Medium tier
     (verifiable via the curated dictionary). (FR-005; SC-002)
3. **Persistence across launches** — quit, select **Hard** on the starting
   page, quit the app, relaunch.
   - Expected: the selector shows **Hard** selected at startup. (FR-002; SC-003)
4. **Display/round consistency** — for each of Easy, Medium, Hard: select it,
   start a round, check the target word's tier in the curated dictionary.
   - Expected: displayed difficulty == round difficulty in 100% of trials.
     (FR-006; SC-004)
5. **Live retranslation** — on the starting page, switch the language
   (Français ↔ English) several times.
   - Expected: the difficulty selector keeps a valid selected item at all
     times; labels switch language; the selection never becomes "None".
     (FR-001, FR-004)
6. **Corrupted preference** — with the app closed, corrupt the stored value by
     writing directly to the dconf backend (e.g.
     `dconf write /org/oxymot/difficulty "'bogus'"`); note that `gsettings set`
     is rejected by the schema `<choices>` constraint, so the dconf/keyfile path
     must be used. Relaunch.
   - Expected: the selector falls back to **Medium**, no crash, no "None".
     (FR-004)

## Rollback / notes

- The fix touches only `src/ui/starting-page.vala` and adds helpers to
  `src/dict/difficulty.vala`; reverting those two files restores prior behavior.
- No GSettings schema change; no migration needed for existing users.
