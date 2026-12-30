[![CI](https://github.com/rducreux31/oxymot/actions/workflows/ci.yml/badge.svg)](https://github.com/rducreux31/oxymot/actions/workflows/ci.yml)

# Oxymot — Multilingual Word-Guessing Game

![Oxymot logo](assets/oxymot-logo.png)

A single-player, offline GNOME desktop game (Vala / GTK 4 / libadwaita) implementing
the Oxymot word-guessing rules: guess a 7–10 letter target word in 8 attempts with
green/orange/red per-letter feedback (standard Wordle repeated-letter rule).
French and English dictionaries are bundled offline; the language defaults to the OS
locale (English fallback) and is changeable on the starting page.

**Game rules in a nutshell:** deduce the target word (7–10 letters) from its
definition in 8 attempts. After each guess, letters are colored: 🟩 green = correct
letter, correct position; 🟧 orange = correct letter, wrong position; 🟥 red =
letter absent. Each attempt must be played within one minute, or it is lost.
Correctly placed letters stay visible in a discovery row to help you. Win by
finding the word before running out of attempts!

**Packaging:** Oxymot is packaged as both **Snap** and **Flatpak** (see the
[Packaging](#packaging) section for build and install instructions).

**The game is playable only through the graphical interface (IHM). No CLI game mode
or debug executable is provided.** Current version: **1.6.0** (1.0.0 recorded the
MAJOR bump for CLI removal; 1.1.0 adds the persistent discovered-letters row;
1.2.0 adds the per-attempt one-minute timer; 1.4.0 adds difficulty modes with a
curated dictionary and definition display; 1.6.0 adds full FR/EN interface
translation, definition placement between discovery row and grid, destructive
styling on Abandon, Enter-to-play, and accessibility announcements).

Built with **Spec Kit**; see `specs/001-oxymot-game/`, `specs/002-quit-abandon-game/`,
`specs/003-help-reveal-letter/`, `specs/004-discovered-letters-row/`,
`specs/005-attempt-timer/`, `specs/008-difficulty-modes/`, and
`specs/010-ui-ergonomics/`. CLI material
in the first two historical feature directories is withdrawn and must not be used as
build or run instructions.

## Features

- 7–10 letter target words, 8 attempts per round.
- **Difficulty modes** (Easy / Medium / Hard): selectable on the starting page,
  persisted via GSettings (default Medium), locked mid-round. Target words are
  drawn from a curated dictionary tier matching the selected difficulty.
- **Curated dictionary with definitions**: target words come from a project-curated
  dictionary (format v2) where each word carries a definition and a difficulty tier.
  The large v1 lists are retained as guess-acceptance lists only.
- **Definition display**: the target word's definition is shown on the game page
  throughout the round (the clue from which the player deduces the word) and in
  the end-round dialog on win/loss. Never shown on abandon.
- **Per-attempt one-minute timer**: each attempt has a 60-second budget with a
  visible countdown next to the attempts indicator. When the minute elapses, the
  attempt is consumed as lost, the cursor advances, and the expired line is
  permanently locked — any partial letters stay visible but frozen with a dimmed
  style. A timeout on the last attempt loses the round and reveals the target.
- Two-pass scoring: green = correct position, orange = wrong position, red = absent;
  each target letter is matched at most once.
- French + English dictionaries bundled via GResource; accent-normalized A–Z input
  (é→E, ç→C, …) on both dictionary words and guesses.
- **Full FR/EN interface translation**: every player-facing string (buttons, labels,
  messages, dialogs, accessibility announcements) is available in both French and
  English via the GTK-free `liboxymot-i18n` catalog library. The UI language follows
  the game language selected on the starting page — switchable live on the starting
  page, fixed for the duration of a round. French plural/agreement forms are handled
  correctly (e.g. "1 essai" / "2 essais").
- **Definition placement**: the target word's definition sits between the
  discovered-letters row and the guess grid on the game page.
- **Keyboard & visual feedback**: the Abandon button carries destructive-action
  styling; pressing Enter on the starting page starts a round (Play button focused);
  confirmation dialogs default to the safe (cancel) action.
- **Accessibility**: all controls and game cells expose localized accessible names
  via the GTK 4 `Gtk.Accessible` API — screen readers announce cell positions,
  letters, and states (empty, filled, correct, wrong position, absent, expired,
  discovered) in the active language.
- Settings (language, word length, optional help) persisted via GSettings and
  changeable only on the starting page, never mid-round.
- **Always-visible discovery row** above the grid (read-only): each correctly
  placed letter appears as soon as it is found and persists until round end.
- **Optional automatic help**, unchecked by default: when enabled at round launch,
  the game can reveal one letter when only 3 attempts remain — counting consumed
  attempts whether they were accepted guesses **or timeouts** — if the round is
  still active and strictly fewer than half of the distinct correctly placed
  positions have been found. It selects the leftmost eligible position and shows
  that letter in the same discovery row (no separate hint row), with the same style
  as player-found letters, and never repeats the reveal in the same round.
- Play again / back to start after a round ends.
- **Quit from any screen**: a visible Quit control on the starting page, game page,
  and end-of-round dialog; the window close button is an equivalent path. Quitting
  mid-round asks for confirmation; other screens quit immediately.
- **Abandon the current round**: confirmation is required; the round ends as
  *abandoned* — neither a win nor a loss, the complete target stays hidden — and the
  starting page is shown.
- All game logic lives in three GTK-free libraries (`liboxymot-core`, `liboxymot-dict`,
  `liboxymot-i18n`) and is exercised directly by automated headless tests, without a
  player-facing CLI.

## Prerequisites

```bash
sudo apt install meson ninja-build valac libgtk-4-dev libadwaita-1-dev libglib2.0-dev
```

## Build, test, run

```bash
meson setup build
meson compile -C build
meson test -C build --print-errorlogs
```

Run the IHM (point GSettings at the compiled schema when running uninstalled):

```bash
GSETTINGS_SCHEMA_DIR=build/data ./build/src/ui/oxymot
```

The automated suites cover core logic, dictionaries, settings, integration
flows, and the full player journey through the graphical interface
(`tests/gui/`: home page, complete rounds, help, timer, abandon/quit
confirmations, end-of-round dialogs, FR/EN strings). All suites run through the
standard entry point:

```bash
meson test -C build --print-errorlogs          # everything, on your display
meson test -C build --suite gui --print-errorlogs   # GUI suite only
```

The GUI tests drive the real production widgets in-process (signal emission,
no screen scraping) and need a display. Headlessly (CI, or a machine without a
display), run them under a virtual X server:

```bash
sudo apt-get install -y xvfb   # once
GDK_BACKEND=x11 WAYLAND_DISPLAY= xvfb-run -a meson test -C build --print-errorlogs
```

The GitHub Actions pipeline runs the whole suite this way on every push.
Historical manual IHM scenarios remain in the feature quickstarts as an
optional supplement; automated coverage is now required by the constitution.

## Project structure

```
src/core/   liboxymot-core — GTK-free game logic (Word, scoring, Round, Settings, logging)
src/dict/   liboxymot-dict — GTK-free dictionary lib (normalize, Language, Dictionary)
src/i18n/   liboxymot-i18n — GTK-free string catalog (StringId, Catalog, FR/EN format helpers)
src/ui/     liboxymot-ui + oxymot — GTK 4 / libadwaita app (thin renderer; no game logic)
data/       dictionaries (GResource), GSettings schema
tests/      unit/{core,dict,i18n} + integration + gui (GLib.Test, run via `meson test`)
packaging/  flatpak/org.oxymot.App.json
snap/       snapcraft.yaml (Snap project, built from repo root)
.github/    workflows/ci.yml (build+test), workflows/release.yml (Snap+Flatpak on tags)
scripts/    prepare-dictionaries (maintainer pipeline)
```

## Dictionaries

Bundled word lists live in `data/dictionaries/{fr,en}.txt` (format v1, see
`specs/001-oxymot-game/contracts/dictionary-format.md`). They are generated by the
maintainer pipeline `scripts/prepare-dictionaries`:

```
source → filter alphabetic → NFD-normalize + strip accents + uppercase
       → keep length 7–10 → dedupe → sort → emit with format header
```

The same normalization is applied to player input at runtime (`src/dict/normalize.vala`).

### Attribution & licenses (see `data/dictionaries/NOTICE.md`)

- **French (`fr.txt`)**: Dicollecte « Classique » v7.7, obtained via the
  LibreOffice dictionaries mirror (`fr_FR/dictionaries/fr.dic` + `fr.aff`,
  <https://github.com/LibreOffice/dictionaries>), expanded and verified with the
  reference Hunspell engine. License: **MPL 2.0**.
- **English (`en.txt`)**: derived from `dwyl/english-words` — **Unlicense**
  (public domain).
- **Definitions (`fr-curated.txt`)**: sourced from **Wiktionnaire**
  (CC BY-SA 4.0), retrieved via `scripts/enrich-definitions.py`.

## Packaging

- **Flatpak**: `flatpak-builder --user --install --force-clean build-flatpak packaging/flatpak/org.oxymot.App.json && flatpak run org.oxymot.App`
- **Snap**: `snapcraft pack --use-lxd` from the repository root (project in `snap/snapcraft.yaml`), then `sudo snap install --dangerous ./oxymot_*.snap`

Both bundle the dictionaries via GResource and the GSettings schema, so they run
fully offline inside the sandbox and install only the IHM executable. Building them
requires `flatpak-builder` / `snapcraft`.

## CI / CD pipelines (GitHub Actions)

Two workflows live in `.github/workflows/`:

- **CI** (`ci.yml`): on every push (all branches) and every pull request, it checks
  out the code, installs the build dependencies (`meson`, `valac`, `libglib2.0-dev`,
  `libgtk-4-dev`, `libadwaita-1-dev`), then runs `meson setup build`,
  `meson compile -C build` and `meson test -C build`. Any build or test failure
  makes the run fail.
- **Release** (`release.yml`): on every pushed tag matching `v*.*.*` (e.g. `v1.2.0`,
  aligned with the `version` in `meson.build`), it first runs the same
  build + test job; only if green does it build the **Snap** package
  (`snapcore/action-build` from `snap/snapcraft.yaml`) and the
  **Flatpak** bundle (`flatpak-builder` in the `gnome-51` container from
  `packaging/flatpak/org.oxymot.App.json`), and uploads both as downloadable artifacts
  on the run page.

### Reading run results

Open the **Actions** tab of the GitHub repository: each run shows its workflow
name, trigger commit/tag, status (green check = success, red cross = failure) and
duration. Click a run to see per-step logs; failed runs highlight the failing step.
On a successful Release run, the `.snap` and `.flatpak` files are downloadable
from the **Artifacts** section at the bottom of the run page.

### Cutting a release

```bash
# 1. Bump `version` in meson.build (MAJOR.MINOR.BUILD), commit and push
# 2. Tag and push:
git tag v1.2.0
git push origin v1.2.0
# 3. Watch the Release run in the Actions tab, then download the artifacts
```

### Store publication (manual, out of scope of the pipelines)

The pipelines only **generate** the packages; publishing is done manually:

- **Snap Store**: `snapcraft upload oxymot_*.snap` then manage the release in the
  Snapcraft dashboard.
- **Flathub**: submit the Flatpak manifest/bundle via the Flathub submission
  process (https://flathub.org/docs/submission).

## License

Application code: see repository root. Bundled dictionaries retain their own
licenses — see `data/dictionaries/NOTICE.md`.
