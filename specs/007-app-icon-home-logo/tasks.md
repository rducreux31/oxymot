# Tasks: App Icon & Home Page Logo

**Input**: Design documents from `specs/007-app-icon-home-logo/` (plan.md, spec.md, research.md, data-model.md, contracts/ui.md, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/ui.md, quickstart.md — all complete.

**Tests**: No new automated test tasks — this feature touches no game logic, library contract, or settings component; IHM rendering is covered by the user-approved temporary exception on automated IHM tests (constitution III, 2026-12-29). Validation is via the existing regression suites plus the manual scenarios in quickstart.md.

**Organization**: Tasks are grouped by user story (US1 = app icon, P1; US2 = home page logo, P2) to enable independent implementation and validation of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2)
- Exact file paths included in descriptions

## Path Conventions

- Single project: `src/`, `data/`, `assets/`, `tests/` at repository root (`/home/rducreux/Projects/oxymot`)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the new launcher metadata file required by US1.

- [x] T001 Create `data/org.oxymot.App.desktop` with `Type=Application`, `Name=Oxymot`, `Comment` (EN) + `Comment[fr]`, `Exec=oxymot`, `Icon=org.oxymot.App`, `Categories=Game;BoardGame;`, `Keywords`, `StartupNotify=true`, `SingleMainWindow=true` (per research.md R-06; the `Icon` value MUST equal the installed icon name per data-model.md → Desktop entry)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Establish the regression baseline before any change. No user story work can begin until this phase is complete.

- [x] T002 Run the baseline build and full regression suite from the repo root: `meson setup build --reconfigure && meson compile -C build && meson test -C build --print-errorlogs`; record that all pre-existing suites pass before any modification

**Checkpoint**: Baseline green — user story implementation can now begin.

---

## Phase 3: User Story 1 — Recognizable application icon (Priority: P1) 🎯 MVP

**Goal**: The Oxymot icon appears on the window, in the task switcher, and in the application launcher (spec US1, FR-001, FR-002; contracts/ui.md → Application shell + launcher entry).

**Independent Test**: Launch the game — the window shows the Oxymot icon; the staged install contains the icon theme files and desktop entry; the launcher lists Oxymot with its icon (quickstart.md scenarios 1–3 + install validation).

### Implementation for User Story 1

- [x] T003 [US1] In `data/meson.build`, install the icon artwork and desktop entry: `install_data` of `../assets/oxymot-icon.svg` renamed to `org.oxymot.App.svg` into `get_option('datadir')/icons/hicolor/scalable/apps`, `../assets/oxymot-icon.png` renamed to `org.oxymot.App.png` into `.../icons/hicolor/1024x1024/apps`, and `org.oxymot.App.desktop` into `.../share/applications`; add `gnome.post_install(gtk_update_icon_cache: true, update_desktop_database: true)` (installed names per data-model.md → Application icon artwork; depends on T001)
- [x] T004 [P] [US1] In `src/ui/main.vala` `activate()`, set the window icon explicitly: `window.set_icon_name("org.oxymot.App")` after window creation (FR-001; independent file from T003)
- [x] T005 [US1] Validate US1 per `quickstart.md`: staged install check (`meson install -C build --destdir /tmp/oxymot-stage` + `find` for `org.oxymot.App*`), then manual scenarios 1–3 (window icon, launcher entry, task switcher); record scenarios as not run if no display is available (depends on T003, T004)

**Checkpoint**: User Story 1 fully functional and testable independently — window, task switcher, and launcher all show the Oxymot icon.

---

## Phase 4: User Story 2 — Game logo on the home page (Priority: P2)

**Goal**: The Oxymot logo is displayed at the top of the starting page, replacing the text title, with the title kept as fallback (spec US2, FR-003…FR-006; contracts/ui.md → Starting page — logo).

**Independent Test**: Launch the game — the starting page shows the logo above the settings controls, scaled proportionally at all window sizes; all controls remain usable; the text title appears only if the logo cannot load (quickstart.md scenarios 4–9).

### Implementation for User Story 2

- [x] T006 [US2] Bundle the logo PNG: in `data/oxymot.gresource.xml` add `<file alias="images/oxymot-logo.png">oxymot-logo.png</file>` under the existing `/org/oxymot` prefix, and in `data/meson.build` pass `assets/` as an additional `source_dir` to `gnome.compile_resources` so the file resolves (resource path `/org/oxymot/images/oxymot-logo.png` per data-model.md → Game logo artwork; research.md R-02; must come after T003 — same file `data/meson.build`)
- [x] T007 [US2] In `src/ui/starting-page.vala`, replace the top text title with a `Gtk.Picture` loaded from resource `/org/oxymot/images/oxymot-logo.png` with `content_fit = CONTAIN`, `can_shrink = true`, `halign = CENTER`; keep the existing "OXYMOT" title label in code and show it only as fallback if the picture cannot be created/loaded (FR-003, FR-004, FR-005; logo MUST NOT be shown simultaneously with the title per contracts/ui.md; depends on T006)
- [x] T008 [US2] Validate US2 per `quickstart.md`: build succeeds (resource compilation guards file presence), then manual scenarios 4–9 (logo display, no duplicate title, controls usable, proportional scaling at minimum window size, logo after round end, light/dark themes, fallback); record scenarios as not run if no display is available (depends on T007)

**Checkpoint**: User Stories 1 AND 2 both work independently — icon everywhere on the desktop, logo on the home page.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Version bump and end-to-end validation across both stories.

- [x] T009 [P] Bump version 1.2.0 → 1.3.0 (MINOR, constitution VI) in root `meson.build` (`version:`) and `snap/snapcraft.yaml` (`version:`) (research.md R-05)
- [x] T010 Run the full `quickstart.md` validation end-to-end: clean build, full regression suite (`meson test -C build --print-errorlogs`), staged install check, all manual IHM scenarios, and Snap/Flatpak packaging builds if the builders are available; do not claim packaging or manual validation without running it

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion — BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational completion; executed in priority order P1 → P2 (US2's T006 edits `data/meson.build`, already modified by US1's T003 — do not parallelize across stories)
- **Polish (Phase 5)**: Depends on all user stories being complete (T009 is file-independent and may run earlier in parallel)

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) — no dependencies on other stories
- **User Story 2 (P2)**: Can start after Foundational (Phase 2) — independent of US1's runtime behavior, but T006 must follow T003 (shared file `data/meson.build`)

### Within Each User Story

- US1: T001 → T003 → T005; T004 parallel with T003
- US2: T006 → T007 → T008 (strictly sequential)
- No test-first ordering applies (no automated tests for this feature; see Tests note above)

### Parallel Opportunities

- T004 (main.vala) can run in parallel with T003 (data/meson.build)
- T009 (version bump, root `meson.build` + `snap/snapcraft.yaml`) can run in parallel with any story task
- US1 and US2 cannot be fully parallelized (shared `data/meson.build`); sequence P1 → P2

---

## Parallel Example: User Story 1

```bash
# After T001 and T002, launch together:
Task: "Install icon artwork and desktop entry in data/meson.build"   # T003
Task: "Set window icon name in src/ui/main.vala"                     # T004 [P]
# Then sequentially:
Task: "Validate US1 per quickstart.md (staged install + scenarios 1-3)"  # T005
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001)
2. Complete Phase 2: Foundational baseline (T002)
3. Complete Phase 3: User Story 1 (T003–T005)
4. **STOP and VALIDATE**: window icon, task switcher, and launcher entry all show the Oxymot icon
5. Deploy/demo if ready — the game becomes findable and recognizable in the launcher

### Incremental Delivery

1. Setup + Foundational → baseline green
2. Add User Story 1 → validate independently → demo (MVP!)
3. Add User Story 2 → validate independently → demo (branded home page)
4. Polish: version bump + full quickstart validation → release 1.3.0

### Parallel Team Strategy

Not applicable beyond the pairs noted above: the feature is small (10 tasks) and US1/US2 share `data/meson.build`; a single developer executing sequentially in priority order is the expected mode.

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps each task to its user story for traceability
- Each user story is independently completable and testable via the quickstart.md scenarios
- No automated tests are added (constitution III IHM exception); the build itself guards resource presence (`gnome.compile_resources` / `install_data` fail on missing files)
- Commit after each task or logical group
- Stop at any checkpoint to validate the story independently
- Avoid: editing `data/meson.build` from two tasks in parallel, claiming manual/packaging validation without running it

---

## Validation Record (2026-12-29, implementation session)

- **T002/T010 baseline & final regression**: `meson setup build --reconfigure && meson compile -C build && meson test -C build --print-errorlogs` — 16/16 suites pass, before and after the changes.
- **T005/T010 staged install**: `meson install -C build --destdir /tmp/oxymot-stage` contains `share/icons/hicolor/scalable/apps/org.oxymot.App.svg`, `share/icons/hicolor/1024x1024/apps/org.oxymot.App.png`, `share/applications/org.oxymot.App.desktop`; `desktop-file-validate` passes on the desktop entry.
- **T009 version check**: `version: '1.3.0'` in root `meson.build` and `snap/snapcraft.yaml`.
- **Manual IHM scenarios** (app launched from the build tree on the developer's display, window captured by the developer):
  - Scenario 4 (logo at top, no simultaneous text title): **PASS** — screenshot shows the six-tile OXYMOT logo above the settings controls, no "OXYMOT" label.
  - Scenario 5 (controls visible and operable below the logo): **PASS** — language dropdown, word-length spin, help checkbox, Play/Quit all visible.
  - Scenario 8 (dark theme): **PASS** — logo recognizable on the dark starting page. Light theme: not run.
  - Scenarios 1–3 (window title-bar icon, launcher entry, task switcher): not run — the capture shows no title bar and the app was not installed into the live desktop environment.
  - Scenario 6 (proportional scaling at minimum window size): not run.
  - Scenario 7 (logo after round end): not run.
  - Scenario 9 (text-title fallback): not run — fallback path not triggered in this environment.
- **Packaging validation (Snap/Flatpak builds)**: not run — builders not invoked in this session.
