# Manual IHM Validation — User Story 1 (feature 011)

**Date**: 2026-12-30
**Validator**: project owner (manual GUI sessions), orchestrated by the coding agent
**Build**: local `builddir` (`meson compile -C builddir`), run with
`GSETTINGS_SCHEMA_DIR=builddir/data`
**Scenarios**: [quickstart.md](./quickstart.md) §Manual IHM validation 1–3

## Results

| # | Scenario | Result | Evidence |
|---|----------|--------|----------|
| 1 | Fresh profile (`gsettings reset-recursively org.oxymot`), launch → selector shows **Medium**, never "None" | ✅ PASS | Owner confirmed display; agent verified post-launch `gsettings get org.oxymot difficulty` → `'medium'` (startup writes nothing) |
| 2 | Immediate play without touching the selector → round uses the Medium tier | ✅ PASS | Owner executed and confirmed |
| 3 | Select **Hard**, quit, relaunch → selector shows **Hard** at startup | ✅ PASS | Agent verified `gsettings get org.oxymot difficulty` → `'hard'` after quit; owner confirmed the selector displayed Hard on relaunch |

## Bug found and fixed during validation

The first validation run exposed a real defect in the initial implementation:
after a settings reset, the app displayed **Easy** and wrote `'easy'` to dconf
by itself at startup. Root cause: `retranslate()` (called at the end of the
constructor) rebuilt the dropdown model via `set_model()`, which emits a
transient `notify["selected"]` (index 0); the change handler — connected in the
constructor — persisted that transient value as EASY.

Fix (in `src/ui/starting-page.vala`):
- a `rebuilding_diff_model` guard suppresses persistence while `retranslate()`
  swaps the model;
- the target selection is resolved **before** the model swap
  (`resolve_selected_index`) and re-applied under the guard, so only genuine
  user changes write settings (FR-007).

After the fix: fresh profile → Medium displayed, and `difficulty` stays
`'medium'` in dconf after startup (verified by the agent). Scenarios 1–3 were
then re-run and passed.

## Notes

- An earlier observation ("Easy at startup") before any reset was **correct
  behavior**: `'easy'` was persisted from a previous session (FR-002), which
  incidentally confirmed persistence works.
- IHM validation performed manually per constitution III temporary exception
  (2026-12-29).
