# IHM Contract: App Icon & Home Page Logo

There is intentionally **no CLI contract**. The graphical interface is the only player interface.

This contract amends the StartingPage and application-shell sections of `specs/001-oxymot-game/contracts/ui.md`. It changes no game rules, no round behavior, and no settings contract.

## Application shell — window icon

- Every window shown by the application MUST display the Oxymot icon (installed in the desktop icon theme under the application ID `org.oxymot.App`), set explicitly via the window's icon name — not a generic default icon.
- The icon MUST be installed under the name `org.oxymot.App` in the hicolor theme (scalable SVG plus 1024×1024 PNG) so the desktop shell, task switcher, and launcher resolve it.

## Application launcher entry

- The installed application MUST ship a desktop entry (`org.oxymot.App.desktop`) with `Icon=org.oxymot.App` and `Exec=oxymot`, so the game appears in the application launcher with the Oxymot icon after installation (including Snap and Flatpak installs, which consume the same installed files under their prefix).

## Starting page — logo

- The starting page MUST display the Oxymot game logo at the top of the page, above the language selector, word-length selector, help checkbox, and the Play/Quit buttons.
- The logo is loaded from the bundled resource `/org/oxymot/images/oxymot-logo.png` and displayed with proportional scaling (`CONTAIN` fit, shrink allowed): it MUST never be distorted, cropped, or stretched, at any window size.
- When the logo is displayed, it **replaces** the plain "OXYMOT" text title (the artwork already contains the game name); the two MUST NOT be shown simultaneously.
- **Fallback**: if the logo resource cannot be loaded, the pre-existing "OXYMOT" text title MUST be shown instead and the page MUST remain fully functional.
- All pre-existing starting-page behavior is unchanged: language selector, word-length selector (7–10), help checkbox, Play button, and Quit button (immediate exit, no confirmation) keep their positions, order, and semantics below the logo.

## Logging

No new structured log events. Existing events are unchanged and must not contain the target, target letters, revealed positions, player guesses, or partial input.

## Validation boundary

No automated tests are added by this feature: it touches no game logic, library contract, or settings component, and IHM rendering is covered by the user-approved temporary exception on automated IHM tests (constitution III, 2026-12-29). All pre-existing unit and integration suites run unchanged as regression. The window icon, launcher entry, logo rendering, fallback, and scaling behavior require the manual scenarios in `quickstart.md` and must be reported as not run when no display is available. The build itself guards resource presence: compilation fails if the logo PNG or icon artwork files are missing.
