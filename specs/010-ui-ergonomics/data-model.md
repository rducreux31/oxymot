# Data Model: Game UI Ergonomics (feature 010)

Phase 1 output. Entities, fields, relationships, validation rules. Canonical
constraints are referenced from contracts; this file is the design-level view.

## Entity: StringId (enum, `Oxymot.I18n`)

Stable identifier for every player-facing string in the application. One enum
value per distinct meaning — never per conjugated fragment — so translations
control word order, agreements, and plurals.

Categories (full inventory with FR/EN texts in [contracts/i18n-catalog.md](contracts/i18n-catalog.md)):

- **Starting page**: language label, word-length label, difficulty label,
  difficulty levels (easy/medium/hard), help checkbox, play, quit.
- **Game page**: attempts indicator (variables: current, max), countdown
  (variable: seconds), abandon, quit, four rejection messages.
- **Confirmation dialogs**: quit heading/body, abandon heading/body, cancel.
- **End-of-round dialog**: win heading, win body (variable: attempts, with
  singular/plural variants), loss heading/body (variable: word), abandoned
  heading/body, back-to-start, play-again, quit.
- **Accessibility announcements**: grid cell (variables: row, column, letter,
  state), discovery cell (variables: column, letter), plus per-state words
  (empty, filled, correct, wrong position, absent, expired, discovered).

Validation rules:

- **V-I18N-1 (completeness)**: every `StringId` MUST have a non-empty FR and EN
  string. Enforced by an automated unit test iterating all enum values.
- **V-I18N-2 (variables)**: strings with variables declare their placeholders;
  format helpers substitute them positionally. Enforced by unit tests per
  format helper.
- **V-I18N-3 (plurals)**: countable nouns provide explicit singular and plural
  variants per language (no naive `+ "s"` concatenation). Enforced by unit
  tests for EN (1 attempt / 2 attempts) and FR (1 essai / 2 essais).
- **V-I18N-4 (no game data)**: catalog strings MUST NOT contain the target
  word, its letters, or round state; the only round-derived value ever
  substituted is the revealed target word in the loss dialog (existing
  behavior, round end only) and the attempts count. Logs never use catalog
  strings (constitution V).

## Entity: Catalog (class, `Oxymot.I18n`, in `liboxymot-i18n`)

GTK-free, stateless lookup service. Depends only on `liboxymot-dict` (for the
`Language` enum).

- `get_string(Language lang, StringId id) → string`: returns the variant for
  the requested language. Pure function of (lang, id).
- `format_attempts(Language lang, int current, int max) → string`
- `format_countdown(Language lang, int seconds) → string`
- `format_win_body(Language lang, int attempts, string word) → string`
  (selects singular/plural variant from `attempts`)
- `format_loss_body(Language lang, string word) → string`
- `format_cell_announcement(Language lang, int row, int col, string letter,
  CellAnnounceState state) → string`
- `format_discovery_announcement(Language lang, int col, string letter_or_empty,
  bool discovered) → string`
- Rejection-message mapping (`RejectReason` → `StringId`) is **not** part of
  this library: `RejectReason` lives in `liboxymot-core` and `liboxymot-i18n`
  must depend only on `liboxymot-dict` (plan.md, Project Structure). The
  mapping is implemented as a UI-layer helper (see tasks.md T014).

Relationships: consumed by `StartingPage`, `GamePage`, `ConfirmDialog`,
`EndRoundDialog`, and `main.vala` (quit/abandon confirms). Language source:
`Oxymot.Core.Settings.language` (existing GSettings key, unchanged schema).

State transitions: none (stateless). Language selection transitions live in
Settings (existing): starting page only, never mid-round.

## Entity: UiLanguage (derived value, not persisted separately)

The language used for all player-facing strings at a given moment.

- On the **starting page**: derived live from `Settings.language`; changes
  immediately when the player changes the dropdown (retranslate pass, R-07).
- In a **round** (game page + dialogs): fixed at round construction from
  `Settings.language`; cannot change mid-round because settings controls are
  not exposed during a round (existing behavior, by construction).

Validation rule: a round's UI language MUST equal the language of the round's
dictionary (they share the same `Settings.language` source).

## Entity: AccessibleCell (UI-layer state mapping)

Per-cell accessibility projection of existing game state; adds no new game
data. For each guess-grid cell and discovery-row cell:

- **role**: cell within a grid (set once at construction).
- **label/description**: localized announcement of position + content + state,
  recomputed wherever the visual state is recomputed (after each accepted
  guess, rejection, timeout, help reveal, and at construction).

State mapping (guess grid): empty → "empty"; current input letter → "filled";
after evaluation → correct / wrong position / absent; timed-out row → expired.
Discovery row: empty → "empty"; discovered (player or help) → "discovered"
with the letter.

Full per-widget contract in [contracts/ui-accessibility.md](contracts/ui-accessibility.md).

## Entity: GamePage zone order (layout invariant)

Vertical order of game-page zones after this feature (FR-001/FR-002):

1. attempts/countdown indicator
2. discovered-letters row
3. definition
4. guess grid
5. message area
6. button row (Abandon [destructive styling], Quit)

Only zone 3's position changes relative to the current build; all other
relations are invariant.
