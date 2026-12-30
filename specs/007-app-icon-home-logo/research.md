# Research: App Icon & Home Page Logo

Feature context: wire the existing artwork (`assets/oxymot-icon.svg/.png`, `assets/oxymot-logo.svg/.png`) into the Oxymot GTK4/libadwaita application (Vala + Meson, app ID `org.oxymot.App`, Snap + Flatpak packaging). All decisions below resolve the technical unknowns; no NEEDS CLARIFICATION remains.

## R-01: How the application icon reaches desktop surfaces

- **Decision**: Install the icon into the freedesktop hicolor icon theme under the **application ID** name: `assets/oxymot-icon.svg` → `share/icons/hicolor/scalable/apps/org.oxymot.App.svg` and `assets/oxymot-icon-512.png` (512×512 derivative of `assets/oxymot-icon.png`) → `share/icons/hicolor/512x512/apps/org.oxymot.App.png`, via Meson `install_data` in `data/meson.build`, plus `gnome.post_install(gtk_update_icon_cache: true, update_desktop_database: true)`. The `oxymot-gschemas` `custom_target` also builds and installs `gschemas.compiled`, so `DESTDIR` packages contain the schema required at startup. Add a desktop-entry template `data/org.oxymot.App.desktop.in` (`Icon=org.oxymot.App`, `Exec=@BINDIR@/oxymot`, categories Game); Meson `configure_file` generates the installed entry with `BINDIR = prefix / bindir`, so `Exec` is absolute. In `main.vala`, set the window icon explicitly with `window.set_icon_name("org.oxymot.App")` so the window/task-switcher icon does not depend on theme lookup heuristics.
- **Rationale**: GTK4/GNOME resolve an application's icon by its application ID; naming the installed icon `org.oxymot.App` makes the launcher entry, window, and task switcher consistent across the desktop, and Snap/Flatpak both pick up desktop file + icon installed under their prefix (`/usr` for Snap, `/app` for Flatpak) with no packaging-specific changes. The explicit `set_icon_name` removes ambiguity for the window icon. The absolute `Exec` path avoids relying on `PATH`, which graphical sessions may not populate with the user binary directory. The 512×512 PNG satisfies Flatpak's maximum raster-icon dimension; the derivative is committed ahead of time, so local, Snap and Flatpak builds share it without introducing image-resize tooling (constitution VII).
- **Alternatives considered**:
  - *Keeping the 1024×1024 PNG*: rejected during the 2026-12-30 packaging validation — Flatpak export rejects raster icons larger than 512×512.
  - *SVG only (scalable)*: rejected as sole channel — some surfaces/sandboxes prefer raster fallbacks; shipping the pre-resized PNG costs nothing.
  - *Generating resized PNGs (16/32/48/256) at build time*: rejected — requires new build dependencies and tooling, violating simplicity (VII); the single 512×512 derivative is committed instead.
  - *Relying on GTK's automatic app-ID icon lookup without `set_icon_name`*: rejected — implicit behavior varies; explicit is deterministic and testable.
  - *Bundling the icon only in GResource*: rejected — a GResource icon is not visible to the desktop shell/launcher; theme installation is required for FR-002.

## R-02: How the logo is displayed on the starting page

- **Decision**: Bundle `assets/oxymot-logo.png` (2560×640) into the existing GResource (`data/oxymot.gresource.xml`, prefix `/org/oxymot`, alias `images/oxymot-logo.png`), adding `assets/` as a second `source_dir` in `gnome.compile_resources`. In `starting-page.vala`, replace the top text title with a `Gtk.Picture` loaded from resource `/org/oxymot/images/oxymot-logo.png`, with `content_fit = CONTAIN`, `can_shrink = true`, `halign = CENTER`. Use `GLib.resources_lookup_data` and `Gdk.Texture.from_bytes` before `Gtk.Picture.for_paintable`, so missing resources and decoding failures throw catchable errors. Keep the existing "OXYMOT" title label as the fallback shown only if the picture cannot be created/loaded (FR-005).
- **Rationale**: PNG is loaded by every GTK4 image backend unconditionally, whereas SVG rendering depends on the runtime's loader (glycin/librsvg) being present inside the strict Snap/Flatpak sandboxes — PNG removes that risk for in-app display. The SVG remains the master artwork and is used for the desktop icon theme (R-01). `Gtk.Picture` with `can_shrink` + `CONTAIN` satisfies FR-004 (proportional scaling, no distortion) and the small-window edge case without manual size math. The GResource mechanism is already used for dictionaries, so this adds no new mechanism (VII).
- **Alternatives considered**:
  - *Display the SVG directly in the Picture*: rejected — loader availability inside sandboxes is not guaranteed (see above).
  - *Install the logo as a file and load from an absolute path*: rejected — breaks inside strict sandboxes and relocation; GResource is the established project pattern.
  - *Keep both logo and text title visible simultaneously*: rejected — duplicate branding; the logo replaces the title when loaded, title remains as fallback only (spec Assumptions).
  - *`Gtk.Picture.for_resource` alone*: rejected during the 2026-12-30 remediation — its constructor does not expose missing-resource/decoding failures as catchable Vala errors, so the fallback could be bypassed; explicit lookup + texture decoding provides a reliable error path.
  - *Fixed-size `Gtk.Image` with pixel-size property*: rejected — `Gtk.Image` pixel-size applies to icon loads, not arbitrary images, and would not scale proportionally on narrow windows.

## R-03: Title replacement vs. coexistence (spec assumption settled)

- **Decision**: When the logo loads successfully it **replaces** the plain "OXYMOT" text title at the top of the starting page; the text title is retained in code and shown only as the fallback (FR-005). All other starting-page widgets are untouched and keep their order below the logo (FR-006).
- **Rationale**: The logo artwork already contains the game name (six colored tiles spelling "Oxymot"), so keeping the text title would duplicate the brand name on screen. Fallback preserves usability if the resource is ever unavailable.
- **Alternatives considered**: logo above the title (duplicate branding), logo below the title (weakens branding), title removed entirely with no fallback (violates FR-005).

## R-04: Testing strategy

- **Decision**: No new automated test files. All existing unit and integration suites run unchanged as regression (`meson test -C build`). The new behavior (window icon, launcher entry, logo rendering, fallback, scaling) is IHM/packaging surface covered by the user-approved temporary exception on automated IHM tests: manual validation scenarios are documented in `quickstart.md` and must be reported as "not run" when no display is available. The build itself acts as a guard: `gnome.compile_resources` fails the build if the logo file is missing, and `install_data` fails if artwork files are absent.
- **Rationale**: Constitution III mandates TDD for game logic, library contracts, settings, and non-IHM components — none of which change here. The exception (2026-12-29) explicitly covers IHM rendering, which is the entirety of this feature's runtime behavior.
- **Alternatives considered**: automated IHM tests — deferred by constitution exception; screenshot-based tests — would require new tooling (VII).

## R-05: Version bump

- **Decision**: MINOR bump 1.2.0 → **1.3.0** in root `meson.build` (`version:`) and `snap/snapcraft.yaml` (`version:`). Flatpak manifest takes the version from the git tag at release time; no change needed there.
- **Rationale**: Additive, backward-compatible change (constitution VI): new visual assets and a desktop entry, no behavior removal. Snap reads its version from `snapcraft.yaml`, so both files must move together.
- **Alternatives considered**: BUILD bump (1.2.1) — rejected: the feature adds user-visible capability (launcher presence, branding), which is MINOR scope under MAJOR.MINOR.BUILD.

## R-06: Desktop entry contents

- **Decision**: New template `data/org.oxymot.App.desktop.in` with: `Type=Application`, `Name=Oxymot`, `Comment` (multilingual word game, FR/EN via `Comment[fr]`), `Exec=@BINDIR@/oxymot`, `Icon=org.oxymot.App`, `Categories=Game;BoardGame;`, `Keywords`, `StartupNotify=true`, `SingleMainWindow=true`. Meson `configure_file` sets `BINDIR` to `prefix / bindir` and generates/installs `org.oxymot.App.desktop`.
- **Rationale**: FR-002/SC-002 require a launcher entry. Standard freedesktop keys keep the entry valid for GNOME, Snap, and Flatpak exports. A bare `Exec=oxymot` relies on `PATH`, which does not reliably include `~/.local/bin` in GDM/Wayland graphical sessions and can make GNOME Shell hide the entry; an absolute configured path works across install prefixes.
- **Alternatives considered**: a static desktop file with bare `Exec=oxymot` — rejected during the 2026-12-30 remediation because graphical sessions do not reliably resolve the binary through `PATH`; Meson `configure_file` keeps the template reviewable while generating the correct absolute path (VII).

## R-07: GApplication registration in the strict Snap sandbox

- **Decision**: Declare a top-level `org-oxymot-app` slot in `snap/snapcraft.yaml` with `interface: dbus`, `bus: session`, and `name: org.oxymot.App`, matching the `GApplication` application ID.
- **Rationale**: The first real Snap startup failed with `AccessDenied ... not allowed to own the service org.oxymot.App due to AppArmor policy`. Snapcraft's D-Bus interface documentation requires an explicit session slot for this well-known name. After adding the slot, the application started and `org.freedesktop.DBus.NameHasOwner('org.oxymot.App')` returned `true`.
- **Alternatives considered**: `ApplicationFlags.NON_UNIQUE` would avoid owning the D-Bus name but would remove single-instance behavior instead of preserving it; rejected.
