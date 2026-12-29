> **Historical notice — CLI withdrawn (2026-12-29):** CLI decisions below are superseded by constitution 2.0.0 and must not be implemented. Oxymot is IHM-only.

# Research: Multilingual Oxymot Game

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Purpose**: Resolve all technical unknowns from the spec before design (Phase 0).

---

## R-01: French dictionary source and license

- **Decision**: Use the **Dicollecte** Hunspell French dictionary (MPL 2.0), filtered to words of 7–10 letters, normalized to uppercase accent-free A–Z, one word per line.
- **Rationale**: Dicollecte is the reference free French dictionary, actively maintained, and MPL 2.0 is file-level copyleft — compatible with bundling in a Snap/Flatpak application as long as the dictionary files remain under MPL 2.0 with attribution. Filtering and normalization are done once at build/prepare time; the app ships only the derived word list.
- **Alternatives considered**:
  - **Grammalecte dictionaries** (GPL/LGPL/MPL tri-license): equally valid; chose Dicollecte for its simpler single-license (MPL 2.0) terms. Can switch if Dicollecte coverage proves insufficient.
  - **Lexique (lexique.org)**: rich lexical database but research-oriented licensing and unnecessary complexity (frequencies, phonetics) for this feature.
- **Action item**: dictionary preparation task (in tasks.md) must record attribution and the MPL 2.0 notice in `data/dictionaries/`.

## R-02: English dictionary source and license

- **Decision**: Use **dwyl/english-words** (Unlicense — public domain equivalent), filtered to 7–10 letters, normalized to uppercase A–Z.
- **Rationale**: Unlicense imposes no attribution or share-alike requirements, keeping packaging simple for both Snap and Flatpak. Coverage (~466k words total) is more than sufficient after length filtering.
- **Alternatives considered**:
  - **SCOWL** (MIT-like/HPND): permissive and high quality, but requires preserving copyright notices; kept as fallback if dwyl coverage or quality is insufficient.
  - **wordfreq** (CC BY-SA 4.0 for data): share-alike on data is undesirable for bundled game content.

## R-03: Vala / GNOME stack versions

- **Decision**: Vala **0.56** (0.56.17 LTS or 0.56.19 stable), **GTK 4**, **libadwaita 1**, **Meson >= 0.59**.
- **Rationale**: This is the current stable GNOME application stack as of December 2026 and the standard toolchain for new GNOME apps. libadwaita provides adaptive layouts and the standard GNOME look (including automatic light/dark handling) with minimal code.
- **Alternatives considered**:
  - **GTK 3**: legacy, not recommended for new GNOME apps in 2026.
  - **Raw GTK 4 without libadwaita**: rejected — libadwaita is the GNOME standard and reduces UI code significantly (YAGNI-friendly).

## R-04: Accent normalization technique (FR-013)

- **Decision**: Unicode NFD decomposition via `string.normalize(length, NormalizeMode.NFD)` followed by filtering out combining characters (`Char.iscombining(c)`), then uppercase. Applied identically to dictionary words at preparation time and to player input at runtime.
- **Rationale**: Standard GLib approach; handles é/è/ê/à/ç etc. correctly (ç decomposes to `c` + combining cedilla U+0327 under NFD). Applying the same function on both sides guarantees comparison and win detection operate on identical normalized forms.
- **Alternatives considered**:
  - **Lookup-table replacement** (explicit é→e map): rejected — incomplete for Unicode and error-prone; NFD is systematic.
  - **ICU library**: rejected — extra dependency; GLib coverage is sufficient for French and English (YAGNI).

## R-05: Build system and project layout

- **Decision**: **Meson + Ninja**, standard GNOME layout: core libraries under `src/core` and `src/dict` built as static/shared Vala libraries, CLI under `src/cli`, GTK app under `src/ui`, resources via **GResource** (`data/oxymot.gresource.xml`).
- **Rationale**: Meson is the standard for Vala/GTK/libadwaita projects; GResource bundles dictionaries and UI assets into the binary, guaranteeing offline operation and simplifying Snap/Flatpak packaging.
- **Alternatives considered**:
  - **Autotools/CMake**: rejected — not standard for modern GNOME/Vala.
  - **Loose dictionary files on disk**: rejected — GResource avoids path/installation issues across Snap and Flatpak sandboxing.

## R-06: Settings persistence

- **Decision**: **GSettings** with a custom schema (`org.oxymot.gschema.xml`): keys `language` (string enum `'fr'` | `'en'`) and `word-length` (int, range 7–10). First-launch default language derived from OS locale (`GLib.get_locale()` → `fr*` → `'fr'`, `en*` → `'en'`, anything else → `'en'` per FR-007).
- **Rationale**: GSettings is the GNOME standard for user preferences, with dconf backend, free persistence and reset semantics; integrates with Snap/Flatpak portals.
- **Alternatives considered**:
  - **Custom JSON config file**: rejected — reinvents GSettings, loses desktop integration.

## R-07: Dictionary storage and lookup

- **Decision**: At startup, load the active language's word list from GResource into a `GLib.HashTable<string>` (set semantics) plus per-length lists for target selection. Lookup is O(1) average.
- **Rationale**: Tens of thousands of words per language fit comfortably in memory (well under 100 MB); hash-based validation meets the < 50 ms guess-evaluation goal with large margin. Per-length lists make random target selection trivial and uniform.
- **Alternatives considered**:
  - **Linear scan of an array**: rejected — O(n) per validation is unnecessary when a hash set is trivial in Vala.
  - **SQLite**: rejected — overkill for read-only static word lists (YAGNI).

## R-08: Random target word selection (FR-010)

- **Decision**: `GLib.Random` seeded from the current time, uniform index into the per-length word list of the active language.
- **Rationale**: Simple, uniform, sufficient for a single-player offline game; no cryptographic randomness needed.
- **Alternatives considered**:
  - **GRand vs external entropy**: GLib.Random is adequate; no security requirement exists.

## R-09: Testing framework (constitution principle III — Test-First)

- **Decision**: **GLib.Test** framework (`TestCase`/`TestSuite`), the standard for Vala/GLib projects. Unit tests for `liboxymot-core` (scoring, round state) and `liboxymot-dict` (normalization, validation, selection); integration tests for dictionary loading from GResource and full round flow via `oxymot-cli`.
- **Rationale**: Native to the stack, no extra dependencies, integrates with `meson test`. TDD red-green-refactor cycles run per library before UI work (constitution III).
- **Alternatives considered**:
  - **External frameworks**: none needed; GLib.Test is sufficient and standard.

## R-10: Packaging (constitution Technology Constraints: Snap + Flatpak)

- **Decision**: Ship both `packaging/snap/snapcraft.yaml` and `packaging/flatpak/org.oxymot.json` from day one; GNOME runtime (freedesktop/gnome) for Flatpak, `core22`/`core24` base with GNOME platform snap for Snap.
- **Rationale**: Constitution mandates both distribution channels; defining manifests early avoids packaging-driven redesign later.
- **Alternatives considered**: none — constraint is constitutional, not optional.

## R-11: Scoring algorithm (FR-004, FR-015 — standard Wordle rule)

- **Decision**: Two-pass evaluation over normalized uppercase words:
  1. **Pass 1 (green)**: for each position `i`, if `guess[i] == target[i]` → `CORRECT_POSITION`; mark that target occurrence consumed.
  2. **Pass 2 (orange/red)**: for each remaining guess position `i`, if `guess[i]` matches an unconsumed target occurrence → `WRONG_POSITION` and consume it; otherwise → `ABSENT`.
- **Rationale**: Implements exactly the user-confirmed "each target letter matched at most once" rule; deterministic, O(n) with n ≤ 10, trivially unit-testable (constitution III).
- **Alternatives considered**:
  - **Single-pass counting**: rejected — produces incorrect results for repeated letters (the exact edge case FR-015 governs).

---

**Result**: all Technical Context unknowns resolved. No NEEDS CLARIFICATION items remain. Ready for Phase 1 design.
