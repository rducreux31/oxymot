# Contract: UI Accessibility & Ergonomics (feature 010)

Contract for the GTK-layer changes of feature 010. Verified by the manual
validation scenarios in [quickstart.md](../quickstart.md) (automated IHM tests
are deferred under the active constitution exception).

## A. Game page zone order (FR-001, FR-002)

Vertical order, top to bottom — invariant except zone 3's new position:

1. Attempts/countdown indicator
2. Discovered-letters row
3. **Definition** (moved here: below discovery row, above guess grid)
4. Guess grid
5. Message area
6. Button row: Abandon, Quit

The definition keeps its existing content, visibility window (whole round),
centering, wrapping, and max width. No overlap or displacement of zones 2 and 4
at any supported window size.

## B. Destructive styling & dialog defaults (FR-007)

- Game page **Abandon** button carries the Adwaita `destructive-action` CSS
  class (visually distinct from the neutral Quit button).
- **Quit** buttons remain neutral (no progress loss outside a round; guarded by
  confirmation mid-round).
- ConfirmDialog (quit mid-round, abandon): confirm response appearance
  DESTRUCTIVE, default response = cancel, close/Escape = cancel — already
  implemented; this feature preserves it and only localizes the strings.
- EndRoundDialog: default response = "Play again" (SUGGESTED), close = "Back to
  start" — unchanged.

## C. Keyboard & focus (FR-008)

- Starting page: Play button holds keyboard focus when the page is shown;
  Enter/Space activates it (native GTK 4 button activation) → starts a round
  with current settings.
- Focus indicator visible on every focusable control on every page (verify the
  custom CSS in `main.vala` does not suppress outlines; add explicit focus
  styling only if needed).
- Tab order follows the visual reading order on starting page, game page, and
  dialogs (GTK 4 default widget-tree order; verify manually).
- Game page letter input behavior unchanged: A–Z, Enter validates, Backspace
  deletes; the page reclaims focus after dialogs (existing behavior preserved).

## D. Accessible names, roles, states (FR-009)

All announcements are localized per the active UI language (catalog contract,
section "Accessibility announcements").

| Widget | Accessible role | Accessible name / announcement | When updated |
|--------|-----------------|-------------------------------|--------------|
| Language dropdown | combo box | LANGUAGE_LABEL + current value | construction, retranslate |
| Word-length spin | spin button | WORD_LENGTH_LABEL + value | construction, retranslate |
| Difficulty dropdown | combo box | DIFFICULTY_LABEL + current level | construction, retranslate |
| Help checkbox | check box | HELP_CHECKBOX | construction, retranslate |
| Play / Quit / Abandon buttons | push button | PLAY / QUIT / ABANDON | construction, retranslate |
| Guess grid container | grid | — (structure only) | construction |
| Guess grid cell | cell | A11Y_CELL: row, column, letter-or-empty, state word | construction; after each accepted guess, rejection, timeout, help reveal |
| Discovery row container | grid | — (structure only) | construction |
| Discovery cell | cell | A11Y_DISCOVERY_CELL: column, letter-or-empty, discovered/empty | construction; after each accepted guess, timeout, help reveal |
| Attempts / countdown labels | static text | ATTEMPTS / TIME_LEFT formatted strings | each refresh (already visual) |
| Definition label | static text | definition text (existing) | construction |
| Message area | static text | rejection message (localized) | on rejection |
| ConfirmDialog | alert dialog | heading + body (localized); responses CANCEL + confirm label | construction |
| EndRoundDialog | alert dialog | heading + body (localized); responses localized | construction |

Cell state words: empty / entered (filled) / correct position / wrong position /
absent / expired attempt (guess grid); empty / discovered (discovery row).

## E. Localization coverage (FR-004…FR-006)

- Every string in contracts/i18n-catalog.md is rendered from the catalog; no
  hardcoded player-facing literal remains in `src/ui/` (verify by grep during
  implementation review).
- UI language = `Settings.language`: live on the starting page (retranslate on
  dropdown change, including difficulty dropdown items), fixed at construction
  for game page and dialogs.
- Variables and plurals per catalog contract (V-I18N-2, V-I18N-3).

## F. Non-goals (verified unchanged)

- No game rule, scoring, timer, dictionary, input-validation, or logging change
  (FR-010): all pre-existing automated suites pass unmodified.
- No settings schema change; no new persisted state.
- No Adwaita widget refactoring (HeaderBar/PreferencesGroup/StatusPage) —
  explicitly out of scope per spec assumptions.
