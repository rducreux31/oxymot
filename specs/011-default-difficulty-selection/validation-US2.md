# Manual IHM Validation — User Story 2 (feature 011)

**Date**: 2026-12-30
**Validator**: project owner (manual GUI sessions), orchestrated by the coding agent
**Build**: local `builddir` with the `rebuilding_diff_model` guard fix (see
[validation-US1.md](./validation-US1.md) §Bug found and fixed during validation)
**Scenarios**: [quickstart.md](./quickstart.md) §Manual IHM validation 4–6

## Results

| # | Scenario | Result | Evidence |
|---|----------|--------|----------|
| 4 | Display/round consistency for Easy, Medium, Hard (select → play → target word tier matches) | ✅ PASS | Owner executed all three tiers and confirmed |
| 5 | Live retranslation: switch language Français ↔ English repeatedly on the starting page → selector always keeps a valid selection, never "None" | ✅ PASS | Owner executed and confirmed |
| 6 | Corrupted preference: `dconf write /org/oxymot/difficulty "'bogus'"` with the app closed, relaunch → selector falls back to **Medium**, no crash, no "None" | ✅ PASS | Agent wrote `'bogus'` (verified via `dconf read` → `'bogus'`); app launched without crash; owner confirmed Medium displayed |

## Notes

- Scenario 6 mechanism: the schema `<choices>` constraint makes GSettings map
  the out-of-choice stored string to the schema default (`"medium"`) on read;
  the `Settings.difficulty` defensive catch (covered by the characterization
  test `tests/unit/core/test_settings.vala` →
  `/settings/difficulty-unknown-falls-back-medium`, keyfile backend) is the
  second line of defense.
- After scenario 6, the corrupted dconf value was cleaned up by the agent
  (key reset to schema default).
- IHM validation performed manually per constitution III temporary exception
  (2026-12-29).
