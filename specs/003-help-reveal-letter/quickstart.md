# Quickstart Validation: Optional Help Reveal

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

- `test_help` passes deterministic trigger, boundary, distinct-position, leftmost-selection, duplicate-letter, rejected-guess (FR-012), persistence, disabled, win, abandon, and constructor-validation cases.
- `test_help_flow` passes with the real French dictionary and verifies settings capture across rounds.
- Existing settings tests verify default `false`, persistence, and reset.
- No `test_cli` target exists and no CLI executable is built or installed.

These are headless core/settings/integration tests, not automated IHM tests.

## Manual IHM validation (required when a display is available)

1. Launch the IHM with default settings. Confirm the starting page shows the help checkbox unchecked.
2. Start a round without checking it. Play through the fifth accepted guess and confirm no help row appears; confirm there is no help control on the game page.
3. Return to the starting page, check help, and start a round. Confirm no letter appears immediately and the checkbox is absent during play.
4. Use a word/guess sequence that leaves strictly fewer than half of distinct positions green after five accepted guesses. Confirm one hint row appears directly above the grid with only the leftmost eligible letter, styled as correct.
5. Submit later guesses. Confirm the hint remains unchanged, input still works, and no second help letter appears.
6. Win on the fifth guess in a separate round and confirm no help appears. Lose after a hint and confirm the complete target appears only in the end-of-round loss dialog. Abandon another round and confirm the complete target remains hidden.
7. Confirm accepted guesses, including a winning guess equal to the target, remain visible in history.

Record these scenarios as **not run** if no graphical display is available; do not infer them from headless tests.

## Packaging validation

Build/test Snap and Flatpak only with their respective tools installed. CLI removal requires verifying that packages install only the IHM executable. Do not claim packaging validation without running the relevant builder.
