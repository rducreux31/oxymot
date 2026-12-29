# Data Model: App Icon & Home Page Logo

This feature introduces **no persisted entities** — no settings keys, no saved state, no database or file formats owned by the application. It delivers two **artwork resources** with defined delivery channels and one fallback rule.

## Entities

### Application icon artwork

- **Represents**: the Oxymot brand image shown on desktop surfaces (window title bar, task switcher/dock, application launcher).
- **Attributes**:
  - Source files (existing, unchanged): `assets/oxymot-icon.svg` (512×512 vector, master), `assets/oxymot-icon.png` (1024×1024 raster).
  - Installed names: `org.oxymot.App.svg` under `icons/hicolor/scalable/apps/`, `org.oxymot.App.png` under `icons/hicolor/1024x1024/apps/` (named after the application ID so the desktop resolves them).
  - Window icon name: `org.oxymot.App` (set explicitly on the main window).
- **Validation rules**: files must exist at build time (`install_data` fails the build otherwise); installed icon name MUST match the application ID exactly (`org.oxymot.App`).

### Game logo artwork

- **Represents**: the Oxymot wordmark (six colored tiles spelling "Oxymot") displayed at the top of the starting page.
- **Attributes**:
  - Source files (existing, unchanged): `assets/oxymot-logo.svg` (1280×320 vector, master), `assets/oxymot-logo.png` (2560×640 raster).
  - Bundled resource path: `/org/oxymot/images/oxymot-logo.png` inside the existing GResource (PNG variant bundled for universal loader support; SVG remains the master artwork).
  - Display widget: `Gtk.Picture`, `content_fit = CONTAIN`, `can_shrink = true`, centered horizontally.
- **Validation rules**:
  - The PNG must be present at build time (`gnome.compile_resources` fails the build otherwise).
  - Aspect ratio MUST be preserved at all window sizes (CONTAIN + can_shrink); the logo MUST NOT push the settings controls or Play/Quit buttons off-screen at the minimum window size.

### Desktop entry (launcher metadata)

- **Represents**: the application's presence in the desktop application launcher.
- **Attributes**: file `data/org.oxymot.App.desktop`; key fields `Name=Oxymot`, `Exec=oxymot`, `Icon=org.oxymot.App`, `Categories=Game;BoardGame;`.
- **Validation rules**: `Icon` value MUST equal the installed icon name (`org.oxymot.App`); `Exec` MUST match the installed binary name (`oxymot`).

## Relationships

- Desktop entry `Icon` → references the **application icon artwork** installed in the icon theme (same name).
- Main window icon name → references the same **application icon artwork**.
- Starting page → displays the **game logo artwork** from the bundled GResource; falls back to the pre-existing "OXYMOT" text title if the logo cannot be loaded.

## State transitions

None. The starting page has a single display state for this feature: logo shown (normal) or text-title fallback (logo unavailable). No persisted state is created, modified, or migrated.
