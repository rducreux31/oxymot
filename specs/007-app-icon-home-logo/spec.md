# Feature Specification: App Icon & Home Page Logo

**Feature Branch**: `007-app-icon-home-logo`

**Created**: 2026-12-29

**Status**: Implemented; all observable validation passes on 2026-12-30, including GNOME 51, Snap lint cleanup, persistent firewall, fallback and GSettings persistence. Remaining: title-bar scenario 1 is not observable in the current environment (T005), and hosted release CI must be observed on the next tag (T010).

**Input**: User description: "ajouter une icone pour l'application et le logo du jeu sur la page d'accueil"

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Recognizable application icon (Priority: P1)

As a player, I want the Oxymot application to show its own icon — in the window title bar, in the task switcher, and in the application launcher — so that I can identify and find the game at a glance instead of seeing a generic placeholder icon.

**Why this priority**: Application identity is the most visible part of the request; without an icon the game looks unfinished in every desktop surface (window, launcher, notifications).

**Independent Test**: Launch the game and verify the window displays the Oxymot icon; check the application launcher entry shows the same icon. Delivers immediate visual identity value on its own.

**Acceptance Scenarios**:

1. **Given** the game is launched, **When** the main window is shown, **Then** the window displays the Oxymot application icon (not a generic default).
2. **Given** the game is installed, **When** the user opens the desktop application launcher, **Then** the Oxymot entry is listed with the Oxymot icon.
3. **Given** the game window is running, **When** the user switches windows (task switcher / dock), **Then** the Oxymot icon represents the application.

---

### User Story 2 — Game logo on the home page (Priority: P2)

As a player, when I open the game I want to see the Oxymot logo on the home (starting) page, so that the game presents a polished, branded welcome screen instead of plain text.

**Why this priority**: This is the second half of the request — branding of the welcome screen. It is independent from the application icon and can be delivered and tested separately.

**Independent Test**: Launch the game and verify the starting page displays the Oxymot logo above the settings and Play button. Delivers welcome-screen branding value on its own.

**Acceptance Scenarios**:

1. **Given** the game is launched, **When** the starting page is displayed, **Then** the Oxymot logo is visible at the top of the page.
2. **Given** a round has ended, **When** the user returns to the starting page, **Then** the logo is still displayed.
3. **Given** the starting page is displayed, **When** the user views it, **Then** all existing controls (language selector, word length, help checkbox, Play and Quit buttons) remain visible and usable.

---

### Edge Cases

- What happens if the logo or icon image resource is missing or fails to load? The page and window MUST still render and remain fully usable (text title "OXYMOT" as fallback on the home page; generic window icon as fallback).
- How does the logo behave on small window sizes? The logo MUST scale down proportionally and MUST NOT push the Play button or settings controls off-screen.
- Does the icon appear correctly in both light and dark desktop themes? The icon SHOULD remain recognizable in both (provided by the existing artwork).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The application MUST display the Oxymot icon as its window icon on every window it shows.
- **FR-002**: The installed application MUST be represented by the Oxymot icon in the desktop application launcher, so the desktop environment can resolve and display it.
- **FR-003**: The starting (home) page MUST display the Oxymot game logo near the top of the page, above the settings controls and the Play button.
- **FR-004**: The logo MUST scale proportionally to fit the available window width without distorting its aspect ratio.
- **FR-005**: If the logo resource cannot be loaded, the starting page MUST fall back to the existing "OXYMOT" text title and remain fully functional.
- **FR-006**: Displaying the logo MUST NOT remove or break any existing starting-page functionality (language selector, word-length selector, help checkbox, Play, Quit).
- **FR-007**: The existing artwork files shipped in the project (`assets/oxymot-icon.*`, `assets/oxymot-logo.*`) MUST be used as the source of the icon and logo. `assets/oxymot-icon-512.png` MUST be a pre-resized derivative of `assets/oxymot-icon.png` and MUST be used as the raster icon for local, Snap and Flatpak installs to satisfy Flatpak's 512×512 maximum; no new design or build-time image tooling is introduced.

### Key Entities *(include if feature involves data)*

- **Application icon artwork**: the existing Oxymot icon image (vector and raster variants), plus its pre-resized 512×512 raster derivative, representing the application on desktop surfaces.
- **Game logo artwork**: the existing Oxymot logo image (vector and raster variants) displayed on the starting page.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of application windows show the Oxymot icon instead of a generic default icon.
- **SC-002**: The application launcher entry shows the Oxymot icon on a standard GNOME desktop after installation.
- **SC-003**: The Oxymot logo is visible on the starting page at first launch and after every return to that page, in 100% of cases.
- **SC-004**: All starting-page controls remain visible and operable with the logo displayed, at the minimum supported window size.
- **SC-005**: With the logo resource unavailable, the starting page still renders and 100% of its controls remain usable (fallback behavior verified by manual validation).

## Assumptions

- The original artwork exists in the project (`assets/oxymot-icon.svg/.png`, `assets/oxymot-logo.svg/.png`); this feature wires it into the application and its packaging. The only added image is the pre-resized `assets/oxymot-icon-512.png` derivative required by Flatpak — no design work is included.
- The logo is displayed in addition to (or in place of) the plain "OXYMOT" text title at the top of the starting page; the exact visual arrangement is a design detail settled during planning, with the text title kept as fallback (FR-005).
- "Application icon" covers the window icon, task switcher/dock representation, and the installed launcher entry; it does not include store listings or marketing material.
- The application targets the GNOME desktop (per project constitution), so icon installation follows standard freedesktop/GNOME conventions.
- Per the constitution's temporary exception, IHM rendering changes are validated through documented manual validation scenarios rather than automated IHM tests.
