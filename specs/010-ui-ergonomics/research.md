# Research: Game UI Ergonomics (feature 010)

Phase 0 output. Each entry records a Decision, its Rationale, and Alternatives considered.

## R-01: Translation mechanism — custom GTK-free catalog library, not gettext

- **Decision**: implement player-facing translations as a new GTK-free static library `liboxymot-i18n` (`src/i18n/`, namespace `Oxymot.I18n`): a `StringId` enum + a `Catalog` class with `get_string(Language, StringId)` and format/plural helpers. Strings live in Vala source, compiled into the binary.
- **Rationale**: the spec (FR-005) requires the UI language to follow the **in-app game language** stored in GSettings and switchable at runtime on the starting page. Gettext selects catalogs from process locale (`setlocale`/`TEXTDOMAIN`), which is process-global, set once at startup, and cannot cleanly follow an in-app setting or switch live between two languages inside one run. The project's constitution (I. Library-First) also mandates that new capabilities start as standalone, independently testable libraries — a catalog library satisfies this and is headlessly testable (constitution III TDD), whereas gettext `.mo` files are runtime data, not a testable library contract. The string count is small (~40 strings × 2 languages), so a full toolchain would be overkill (constitution VII).
- **Alternatives considered**:
  - *Gettext with `setlocale(LC_ALL, "fr")` at runtime*: rejected — process-global side effects, affects GLib/GTK internals, fragile across Flatpak/Snap, and still keyed to locale rather than the game-language setting.
  - *Gettext with two domains and manual `dgettext` switching*: rejected — same runtime-switching awkwardness plus new build tooling (xgettext, .po/.mo compilation, gresource or install rules) for ~80 strings.
  - *Runtime JSON/resource files per language*: rejected — adds file loading, error paths, and packaging concerns; compiled-in Vala strings are simpler and offline-safe by construction.

## R-02: Accessibility API — GTK 4 `Gtk.Accessible` properties

- **Decision**: use the GTK 4 accessibility API available in the project's GTK 4.22 / libadwaita 1.9 stack: set accessible **role** on containers (grid, rows) and update **label**/**description** properties on controls and cells via `Gtk.Accessible.update_property()` (Vala: callable on any widget through the `Gtk.Accessible` interface). Guess-grid and discovery cells get localized announcements of position (row/column) and state (empty, filled, correct, wrong position, absent, expired, discovered), refreshed wherever the visual state is refreshed.
- **Rationale**: this is the platform-native mechanism; screen readers (Orca) consume it directly. No third-party dependency. Announcements must be localized (FR/EN) like all player-facing strings → they are catalog entries with variables (see contracts/i18n-catalog.md).
- **Alternatives considered**:
  - *Custom off-screen text description only*: rejected — not exposed to assistive technology.
  - *`Gtk.Accessible` relation labels only (`accessible_label` widget property)*: insufficient for dynamic per-cell state; `update_property` covers both static names and dynamic state announcements.

## R-03: Destructive-action styling

- **Decision**: add the Adwaita `destructive-action` CSS class to the game page **Abandon** button. The **Quit** button stays neutral. ConfirmDialog already sets `Adw.ResponseAppearance.DESTRUCTIVE` on the confirm response and `set_default_response("cancel")` — verified conformant to FR-007's dialog requirement; only its strings move to the catalog.
- **Rationale**: `destructive-action` is the GNOME HIG / Adwaita standard for actions that destroy user progress; Abandon ends the round without win/loss. Quit loses nothing when no round is active and is guarded by the destructive confirm dialog mid-round, so neutral styling is correct for it.
- **Alternatives considered**: styling Quit as destructive too — rejected (no data loss outside a round; over-signaling dilutes the semantic). Custom red CSS — rejected (reinvents the platform class).

## R-04: Enter-to-play and focus behavior

- **Decision**: on `StartingPage` realize, grab keyboard focus on the **Play** button; GTK 4 natively activates a focused button on Enter/Space, giving Enter-to-play without new key handling. Verify (manual validation) that focus rings are visible — check the custom CSS in `main.vala` does not suppress outlines; add explicit `:focus` styling only if suppression is found. Focus order: GTK 4 default tab order follows widget-tree order, which already matches the visual reading order on all pages — verify manually, no code change expected.
- **Rationale**: minimal-code path (constitution VII) that uses native widget activation instead of a custom key controller; the game page already reclaims focus to itself for letter input, so no conflict.
- **Alternatives considered**: `window.set_default_widget(play_button)` — rejected: the page is a `Gtk.Box` swapped via `set_content`, and default-widget wiring across page swaps is more fragile than realize-time focus. A custom `EventControllerKey` for Enter — rejected: duplicates native button activation.

## R-05: Definition placement

- **Decision**: in `GamePage`'s constructor, move the `append(definition_label)` call to after `append(discovery_grid)` (and its `update_discovery_row()`), i.e. between the discovery row and the guess grid. Nothing else changes: same label, same CSS class, same wrap/center properties, same update triggers.
- **Rationale**: the entire requirement is zone order; the constructor appends zones sequentially, so the change is one moved statement. Zero behavioral risk to game logic.
- **Alternatives considered**: `Gtk.Box.reorder_child_after()` post-construction — rejected: less readable than ordering the appends correctly in the first place.

## R-06: Rejection messages — move from core to the catalog

- **Decision**: `RejectReason` (enum) stays in `liboxymot-core` unchanged (game logic). The player-facing message mapping currently in `RejectReason.to_message()` moves to the i18n catalog as four `StringId` entries (WRONG_LENGTH, NOT_IN_DICTIONARY, INVALID_CHARACTERS, ROUND_ENDED); the UI maps `RejectReason → StringId` and renders via the catalog. `to_message()` becomes unused by the UI: remove it (and any test referencing the literal strings) in the implementation tasks, since player-facing text belongs to the catalog, not the core library — but verify no test depends on it first.
- **Rationale**: FR-004/FR-006 require rejection messages in both languages with correct French phrasing; core must stay locale-free game logic (it currently returns hardcoded English fragments). Keeping the enum in core preserves all existing game-logic tests (they assert on the enum, not the text).
- **Alternatives considered**: passing Language into core — rejected: pollutes the GTK-free game-logic library with presentation concerns (constitution I layering). Keeping `to_message()` as a deprecated wrapper — rejected: dead code (constitution VII), removed instead after verifying test independence.

## R-07: Live retranslation on the starting page

- **Decision**: `StartingPage` keeps references to its labels/checkbox/buttons and implements a private `retranslate()` that re-applies catalog strings for the current `settings.language`; it runs once at construction and again on every language-dropdown change. The difficulty dropdown's item labels (Facile/Moyen/Difficile vs Easy/Medium/Hard) are refreshed by rebuilding its `Gtk.StringList` model in `retranslate()` while preserving the current selection. Language endonyms ("Français"/"English") never translate. In-round language is fixed: `GamePage` and dialogs read the language once at construction from `Settings` (settings are not mutable mid-round by construction, FR-008 of the original spec).
- **Rationale**: spec FR-005 requires immediate update of starting-page texts on selection change; a single retranslate pass is the simplest structure that guarantees no string is missed. Rebuilding the small dropdown model avoids index-mapping bugs.
- **Alternatives considered**: rebuilding the whole page on language change — rejected: loses focus/state and is heavier. Binding-based reactive i18n — rejected: over-engineering for ~10 strings on one page.

## R-08: Versioning

- **Decision**: MINOR bump 1.5.0 → 1.6.0 in `meson.build`.
- **Rationale**: additive player-visible feature (translation, a11y, layout, styling); no settings-schema change, no breaking change (constitution VI). Note: `RejectReason.to_message()` is removed from `liboxymot-core` (R-06/T017) — not a breaking change because liboxymot-core is an internal build-time library with no external/shipped consumers.
- **Alternatives considered**: BUILD bump — rejected: player-visible feature content exceeds a build-level change, and the project's own precedent (009: content feature → MINOR) sets the pattern.

## R-09: Testing strategy for IHM vs library changes

- **Decision**: split verification by layer. (a) `liboxymot-i18n` (GTK-free): full TDD — unit tests RED-first (catalog completeness, format/plural helpers, language switching) plus a headless integration test catalog × Settings. (b) All GTK changes (definition position, destructive class, focus, a11y properties, live retranslation): manual validation only, per the 2026-12-29 constitution exception on automated IHM tests; concrete scenarios with expected outcomes are documented in quickstart.md. (c) All pre-existing suites run as regression (proves FR-010: no game-logic change); the only permitted test modification is updating assertions that referenced the removed `RejectReason.to_message()` literals (T017), per SC-005.
- **Rationale**: mirrors the accepted pattern of features 001–009 and the constitution's temporary exception; keeps the TDD guarantee exactly where the constitution demands it (non-IHM components).
- **Alternatives considered**: introducing automated IHM tests now — rejected: explicitly deferred by the user-approved constitution exception; reintroducing them requires a constitution amendment, out of this feature's scope.
