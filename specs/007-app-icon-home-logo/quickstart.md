# Quickstart Validation: App Icon & Home Page Logo

## Prerequisites

- Meson, Ninja, Vala, GLib/GTK development files, and the project's existing build dependencies.
- The existing artwork files present: `assets/oxymot-icon.svg`, `assets/oxymot-icon.png`, `assets/oxymot-logo.svg`, `assets/oxymot-logo.png`.
- Run commands from `/home/rducreux/Projects/oxymot` (or the equivalent checkout root).

## Build validation

```bash
meson setup build --reconfigure
meson compile -C build
meson test -C build --print-errorlogs
```

Expected:

- The build succeeds; `gnome.compile_resources` bundles `oxymot-logo.png` (build fails if the file is missing) and `install_data` targets resolve the icon artwork and the new desktop entry.
- All pre-existing unit and integration suites pass unchanged (`test_word`, `test_scoring`, `test_round`, `test_discovery`, `test_game_flow`, `test_discovery_flow`, `test_settings`, `test_settings_lock`, `test_replay`, `test_help`, `test_timeout`, `test_help_flow`, `test_timeout_flow`, dict suites) — this feature touches no game logic, so they serve as regression only.
- No new automated tests exist for this feature (IHM/packaging surface, covered by the constitution's temporary IHM-test exception); do not claim automated coverage of the rendering behavior.

## Install validation (staged)

```bash
meson install -C build --destdir /tmp/oxymot-stage
find /tmp/oxymot-stage -name "org.oxymot.App*"
```

Expected: the staged tree contains `.../share/icons/hicolor/scalable/apps/org.oxymot.App.svg`, `.../share/icons/hicolor/1024x1024/apps/org.oxymot.App.png`, and `.../share/applications/org.oxymot.App.desktop`, with `Icon=org.oxymot.App` and `Exec=oxymot` in the desktop entry.

## Manual IHM validation (required when a display is available)

1. Install the application locally (or run from the build tree with the icon theme updated) and launch it. Confirm the **main window shows the Oxymot icon** in its title bar, not a generic default.
2. Open the desktop application launcher. Confirm the **Oxymot entry appears with the Oxymot icon**.
3. With the game running, open the task switcher / dock. Confirm the **Oxymot icon represents the application**.
4. On the starting page, confirm the **Oxymot logo is displayed at the top**, above the language selector, and that the plain "OXYMOT" text title is **not** shown simultaneously.
5. Confirm all starting-page controls remain **visible and operable** below the logo: language selector, word-length selector, help checkbox, Play and Quit buttons.
6. Resize the window to its minimum size. Confirm the **logo scales down proportionally** (no distortion, no cropping) and no control is pushed off-screen.
7. Play a round to its end and return to the starting page. Confirm the **logo is still displayed**.
8. Check the starting page in both **light and dark** desktop themes. Confirm the logo remains recognizable in both.
9. Fallback scenario (if reproducible in the development environment, e.g., by temporarily pointing the resource lookup at a missing path): confirm the **"OXYMOT" text title is shown instead of the logo** and the page remains fully functional. If the fallback cannot be triggered in the environment, record it as not run.

Record these scenarios as **not run** if no graphical display is available; do not infer them from headless tests.

## Packaging validation

- **Snap**: rebuild with `snapcraft` (root `snap/snapcraft.yaml`, version bumped to `1.3.0`); install the snap and repeat manual scenarios 1–4 inside the strict sandbox — the icon and desktop entry are consumed from the snap's prefix, and the logo from the bundled GResource.
- **Flatpak**: rebuild with `flatpak-builder` using `packaging/flatpak/org.oxymot.App.json` (no manifest change required; it consumes the Meson install under `/app`); repeat manual scenarios 1–4.
- Do not claim packaging validation without running the relevant builder.

## Version check

Confirm the version bump is present in both places: root `meson.build` (`version: '1.3.0'`) and `snap/snapcraft.yaml` (`version: '1.3.0'`).
