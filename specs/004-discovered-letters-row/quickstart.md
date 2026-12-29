# Quickstart Validation: Persistent Discovered-Letters Row

## Prerequisites

- Meson, Ninja, Vala, GLib/GTK development files, and the project's existing build dependencies.
- Run commands from `/home/rducreux/Projects/oxymot2` (or the equivalent checkout root).

## Automated validation

```bash
meson setup build --reconfigure
meson compile -C build
meson test -C build --print-errorlogs
```

Expected:

- `test_discovery` (new, unit-core suite) passes: empty round discovers nothing; green positions become discovered after accepted guesses; orange/red evaluations never discover; accumulation and persistence across guesses; rejected guesses (wrong length, not in dictionary, invalid characters) leave the set unchanged; duplicate letters discover only the exact green position; help position is unioned into the set; a winning guess discovers all positions; out-of-range positions return false; `correctly_placed_count()` equals the number of discovered positions.
- `test_discovery_flow` (new, integration suite) passes with the real French dictionary: after each accepted guess of full rounds, the discovered set reported by the public `Round` API matches an independently computed union of green positions plus the help position.
- All pre-existing suites (`test_word`, `test_scoring`, `test_round`, `test_help`, `test_game_flow`, `test_settings`, `test_settings_lock`, `test_replay`, `test_help_flow`, dict suites) still pass — in particular `test_help` confirms the `correctly_placed_count()` refactor preserved spec-003 thresholds and help behavior.

These are headless core/integration tests, not automated IHM tests.

## Manual IHM validation (required when a display is available)

1. Launch the IHM and start a round. Confirm the discovery row is **visible directly above the grid from the start**, with all cells empty, aligned with the grid columns.
2. Type a guess and validate it. Confirm each correctly placed (green) letter appears in the discovery row at its position with the green style; orange/red positions leave their cells empty. The attempts indicator advances exactly once for this accepted guess; refreshing the row never changes the attempt count, submits a guess, or triggers a win/loss/help transition (spec FR-009).
3. Submit further guesses. Confirm discovered letters **persist unchanged** and new green positions add to the row.
4. Submit a rejected guess (wrong length or unknown word). Confirm the row is unchanged.
5. **Read-only check**: with the row partially filled, type letters, press Backspace and Enter, and click on the row. Confirm input only ever appears in the current guess row and the discovery row never changes or takes focus.
6. Start a round with help enabled and reach the help trigger (five accepted guesses, fewer than half of positions green). Confirm the help letter appears **in the same discovery row**, with no separate hint row anywhere.
7. Win a round. Confirm the row shows the complete word (all positions found) and the win dialog appears as before.
8. Lose a round. Confirm the row still shows only discovered positions and the complete target appears only in the end-of-round loss dialog. Abandon another round and confirm the target remains hidden.

Record these scenarios as **not run** if no graphical display is available; do not infer them from headless tests.

## Packaging validation

No packaging change is required by this feature (no new executable, schema key, or resource). Snap/Flatpak builds need only be re-run if the release process requires it; do not claim packaging validation without running the relevant builder.
