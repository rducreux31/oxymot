# Contract: i18n String Catalog (feature 010)

Contract of `liboxymot-i18n` (`Oxymot.I18n.Catalog`). This table is the
authoritative inventory of player-facing strings: every `StringId`, its English
and French text, and its variables. Implementation MUST match this contract;
the completeness unit test (V-I18N-1) iterates all `StringId` values and
asserts both variants are non-empty.

Notation: `{n}` = integer variable, `{s}` = string variable, `{n}|{n}p` =
singular|plural variants selected by count.

## Starting page

| StringId | English | French | Variables |
|----------|---------|--------|-----------|
| LANGUAGE_LABEL | `Language:` | `Langue :` | — |
| WORD_LENGTH_LABEL | `Word length:` | `Longueur du mot :` | — |
| DIFFICULTY_LABEL | `Difficulty:` | `Difficulté :` | — |
| DIFFICULTY_EASY | `Easy` | `Facile` | — |
| DIFFICULTY_MEDIUM | `Medium` | `Moyen` | — |
| DIFFICULTY_HARD | `Hard` | `Difficile` | — |
| HELP_CHECKBOX | `Enable automatic help` | `Activer l'aide automatique` | — |
| PLAY | `Play` | `Jouer` | — |
| QUIT | `Quit` | `Quitter` | — |

Language dropdown items are endonyms and never translate: `Français`, `English`.

## Game page

| StringId | English | French | Variables |
|----------|---------|--------|-----------|
| ATTEMPTS | `Attempt {n}/{n}` | `Essai {n}/{n}` | current, max |
| TIME_LEFT | `Time left: {n}s` | `Temps restant : {n}s` | seconds |
| ABANDON | `Abandon` | `Abandonner` | — |
| REJECT_WRONG_LENGTH | `Wrong length` | `Longueur incorrecte` | — |
| REJECT_NOT_IN_DICTIONARY | `Not in dictionary` | `Mot absent du dictionnaire` | — |
| REJECT_INVALID_CHARACTERS | `Invalid characters` | `Caractères invalides` | — |
| REJECT_ROUND_ENDED | `Round is over` | `La partie est terminée` | — |

Note: current English rejection messages are lowercase fragments
(`wrong length`…); the catalog normalizes them to sentences. This is a
deliberate, spec-approved copy change (FR-004), not a behavior change.

## Confirmation dialogs (quit mid-round, abandon)

| StringId | English | French | Variables |
|----------|---------|--------|-----------|
| QUIT_CONFIRM_HEADING | `Quit Oxymot?` | `Quitter Oxymot ?` | — |
| QUIT_CONFIRM_BODY | `The round in progress will be lost.` | `La partie en cours sera perdue.` | — |
| ABANDON_CONFIRM_HEADING | `Abandon round?` | `Abandonner la partie ?` | — |
| ABANDON_CONFIRM_BODY | `The current round will end without a win or a loss.` | `La partie en cours se terminera sans victoire ni défaite.` | — |
| CANCEL | `Cancel` | `Annuler` | — |

Confirm response labels reuse QUIT / ABANDON. Dialog behavior contract
(unchanged, already conformant): confirm response appearance DESTRUCTIVE,
default response = cancel, close response = cancel.

## End-of-round dialog

| StringId | English | French | Variables |
|----------|---------|--------|-----------|
| WIN_HEADING | `Congratulations!` | `Félicitations !` | — |
| WIN_BODY | `You found the word in {n} attempt.{n}p` | `Vous avez trouvé le mot en {n} essai.{n}p` | attempts (singular/plural), word appended after a blank line |
| WIN_BODY plural EN | `...in {n} attempts.` | — | |
| WIN_BODY plural FR | — | `...en {n} essais.` | |
| LOSS_HEADING | `Game over` | `Partie terminée` | — |
| LOSS_BODY | `The word was {s}.` | `Le mot était {s}.` | word (revealed at round end only) |
| ABANDONED_HEADING | `Round abandoned` | `Partie abandonnée` | — |
| ABANDONED_BODY | `The round was abandoned. The word stays hidden.` | `La partie a été abandonnée. Le mot reste caché.` | — |
| BACK_TO_START | `Back to start` | `Retour à l'accueil` | — |
| PLAY_AGAIN | `Play again` | `Rejouer` | — |

Win body layout (unchanged): sentence, blank line, then the target word.

## Accessibility announcements

| StringId | English | French | Variables |
|----------|---------|--------|-----------|
| A11Y_CELL | `Row {n}, column {n}: {s}, {s}` | `Ligne {n}, colonne {n} : {s}, {s}` | row, column, letter-or-empty-word, state word |
| A11Y_CELL_EMPTY_LETTER | `empty` | `vide` | — |
| A11Y_STATE_FILLED | `entered` | `saisie` | — |
| A11Y_STATE_CORRECT | `correct position` | `bonne position` | — |
| A11Y_STATE_WRONG_POSITION | `wrong position` | `mal placée` | — |
| A11Y_STATE_ABSENT | `absent` | `absente` | — |
| A11Y_STATE_EXPIRED | `expired attempt` | `essai expiré` | — |
| A11Y_STATE_DISCOVERED | `discovered` | `découverte` | — |
| A11Y_DISCOVERY_CELL | `Column {n}: {s}, {s}` | `Colonne {n} : {s}, {s}` | column, letter-or-empty, state |

Static control names (buttons, dropdowns, spin button, checkbox) reuse the
visible catalog strings above as their accessible names — no duplicate IDs.

## Format helpers (catalog public API)

- `get_string(Language, StringId) → string`
- `format_attempts(Language, int current, int max) → string` → ATTEMPTS
- `format_countdown(Language, int seconds) → string` → TIME_LEFT
- `format_win_body(Language, int attempts, string word) → string` → WIN_BODY
  with singular/plural selection (V-I18N-3) and word appended after a blank line
- `format_loss_body(Language, string word) → string` → LOSS_BODY
- `format_cell_announcement(Language, int row, int col, string letter_or_empty,
  CellAnnounceState state) → string` → A11Y_CELL
- `format_discovery_announcement(Language, int col, string letter_or_empty,
  bool discovered) → string` → A11Y_DISCOVERY_CELL
- Rejection mapping (`RejectReason` → REJECT_* IDs, ROUND_ENDED → REJECT_ROUND_ENDED)
  is a UI-layer helper, not part of the catalog public API (dependency rule:
  i18n depends only on dict — plan.md).

## Validation rules (testable)

- **V-I18N-1**: every StringId has non-empty FR and EN strings (unit test
  iterating the enum).
- **V-I18N-2**: format helpers substitute all declared variables (unit tests
  with representative values, both languages).
- **V-I18N-3**: WIN_BODY selects singular for 1 and plural for ≥2 in both
  languages (unit tests: 1 and 2+ attempts, FR and EN).
- **V-I18N-4**: no catalog string contains placeholders other than those
  declared above; no catalog string is ever written to logs (design constraint,
  verified by code review — logging call sites are unchanged).
