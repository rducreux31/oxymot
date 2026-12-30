# Quickstart Validation: App Icon & Home Page Logo

## Prerequisites

- Meson, Ninja, Vala, GLib/GTK development files, and the project's existing build dependencies.
- The artwork files present: `assets/oxymot-icon.svg`, `assets/oxymot-icon.png`, `assets/oxymot-icon-512.png` (512×512 derivative), `assets/oxymot-logo.svg`, `assets/oxymot-logo.png`.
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
find /tmp/oxymot-stage -name "org.oxymot.App*" -o -name "gschemas.compiled"
gsettings --schemadir /tmp/oxymot-stage/usr/local/share/glib-2.0/schemas list-schemas | grep '^org.oxymot$'
```

Expected: the staged tree contains `.../share/icons/hicolor/scalable/apps/org.oxymot.App.svg`, `.../share/icons/hicolor/512x512/apps/org.oxymot.App.png`, `.../share/applications/org.oxymot.App.desktop`, and `.../share/glib-2.0/schemas/gschemas.compiled`. The desktop entry has `Icon=org.oxymot.App` and `Exec=<prefix>/<bindir>/oxymot` (an absolute path generated from `data/org.oxymot.App.desktop.in` by Meson `configure_file`). Verify that the installed PNG is exactly 512×512 and that `gsettings list-schemas` finds `org.oxymot`.

Note: Meson skips `gnome.post_install` scripts when `DESTDIR` is set. The `oxymot-gschemas` `custom_target` nevertheless builds and installs `gschemas.compiled`, so staged installs validate the schema. Only icon/desktop cache updates still require a real install or the Snap/Flatpak packaging scenarios.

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

- **Snap**: rebuild with `snapcraft` (root `snap/snapcraft.yaml`, version bumped to `1.3.0`); verify that the archive contains `gschemas.compiled` and the 512×512 PNG, install the snap and repeat manual scenarios 1–4 inside the strict sandbox. The `org.oxymot.App` session D-Bus slot is required for `GApplication` registration under AppArmor; startup MUST NOT report `AccessDenied`. The icon and desktop entry are consumed from the snap's prefix, and the logo from the bundled GResource.
- **Flatpak**: rebuild with `flatpak-builder` using `packaging/flatpak/org.oxymot.App.json` (GNOME 51 runtime/Sdk; it consumes the Meson install under `/app`); repeat manual scenarios 1–4. The release workflow uses the matching `gnome-51` container image.
- Do not claim packaging validation without running the relevant builder.

### LXD/Docker troubleshooting

If the Snapcraft container cannot make outbound connections while the host can, check whether Docker sets `FORWARD` to `DROP` without allowing `lxdbr0`. The validated persistent fix is the idempotent `packaging/lxd-docker-forward.service` unit:

```bash
sudo install -m 0644 packaging/lxd-docker-forward.service /etc/systemd/system/lxd-docker-forward.service
sudo systemctl daemon-reload
sudo systemctl enable --now lxd-docker-forward.service
```

The unit checks for existing rules before inserting them, starts after Docker/LXD, and uses `PartOf=docker.service` to reapply the rules after a Docker restart. Its restart was verified on 2026-12-30 without duplicate rules; an actual Docker daemon restart also preserved both services and rules, and LXD HTTPS connectivity returned HTTP 200. Manual equivalents, if needed for one session only, are `sudo iptables -I DOCKER-USER 1 -i lxdbr0 -j ACCEPT` and `sudo iptables -I DOCKER-USER 1 -o lxdbr0 -j ACCEPT`.

## Version check

Confirm the version bump is present in both places: root `meson.build` (`version: '1.3.0'`) and `snap/snapcraft.yaml` (`version: '1.3.0'`).
