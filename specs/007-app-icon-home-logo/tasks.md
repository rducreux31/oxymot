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

- [x] T001 Create `data/org.oxymot.App.desktop.in` with `Type=Application`, `Name=Oxymot`, `Comment` (EN) + `Comment[fr]`, `Exec=@BINDIR@/oxymot`, `Icon=org.oxymot.App`, `Categories=Game;BoardGame;`, `Keywords`, `StartupNotify=true`, `SingleMainWindow=true`; generate the installed entry with Meson `configure_file` so `Exec` contains the absolute binary path (per research.md R-06; the `Icon` value MUST equal the installed icon name per data-model.md → Desktop entry)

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

- [x] T003 [US1] In `data/meson.build`, install the icon artwork and desktop entry: `install_data` of `../assets/oxymot-icon.svg` renamed to `org.oxymot.App.svg` into `get_option('datadir')/icons/hicolor/scalable/apps`, `../assets/oxymot-icon-512.png` renamed to `org.oxymot.App.png` into `.../icons/hicolor/512x512/apps`, and `org.oxymot.App.desktop` generated from `.desktop.in` by `configure_file` into `.../share/applications` with `BINDIR = prefix / bindir`; install `gschemas.compiled` from the `oxymot-gschemas` `custom_target` and add `gnome.post_install(gtk_update_icon_cache: true, update_desktop_database: true)` (installed names per data-model.md → Application icon artwork; depends on T001)
- [x] T004 [P] [US1] In `src/ui/main.vala` `activate()`, set the window icon explicitly: `window.set_icon_name("org.oxymot.App")` after window creation (FR-001; independent file from T003)
- [ ] T005 [US1] Complete US1 validation per `quickstart.md`: scenarios 2 (launcher) and 3 (task switcher/dock) **PASS** in both Flatpak GNOME 51 and the cleaned Snap. Scenario 1 (title-bar icon) is **not observable** because this GNOME environment shows no title bar; keep open only for validation in an environment with a title bar or an equivalent window-icon inspection (depends on T003, T004)

**Checkpoint**: User Story 1 implementation is complete; desktop validation remains open in T005.

---

## Phase 4: User Story 2 — Game logo on the home page (Priority: P2)

**Goal**: The Oxymot logo is displayed at the top of the starting page, replacing the text title, with the title kept as fallback (spec US2, FR-003…FR-006; contracts/ui.md → Starting page — logo).

**Independent Test**: Launch the game — the starting page shows the logo above the settings controls, scaled proportionally at all window sizes; all controls remain usable; the text title appears only if the logo cannot load (quickstart.md scenarios 4–9).

### Implementation for User Story 2

- [x] T006 [US2] Bundle the logo PNG: in `data/oxymot.gresource.xml` add `<file alias="images/oxymot-logo.png">oxymot-logo.png</file>` under the existing `/org/oxymot` prefix, and in `data/meson.build` pass `assets/` as an additional `source_dir` to `gnome.compile_resources` so the file resolves (resource path `/org/oxymot/images/oxymot-logo.png` per data-model.md → Game logo artwork; research.md R-02; must come after T003 — same file `data/meson.build`)
- [x] T007 [US2] In `src/ui/starting-page.vala`, replace the top text title with a `Gtk.Picture` loaded from resource `/org/oxymot/images/oxymot-logo.png` with `content_fit = CONTAIN`, `can_shrink = true`, `halign = CENTER`; load the bytes with `GLib.resources_lookup_data`, decode them with `Gdk.Texture.from_bytes`, and create the picture with `Gtk.Picture.for_paintable` so loading/decoding errors reach the fallback; keep the existing "OXYMOT" title label in code and show it only as fallback if the picture cannot be created/loaded (FR-003, FR-004, FR-005; logo MUST NOT be shown simultaneously with the title per contracts/ui.md; depends on T006)
- [x] T008 [US2] Complete US2 validation per `quickstart.md`: scenarios 4, 5, 6, 7 and manual 9 **PASS** on 2026-12-30; light theme scenario 8 **PASS**, complementing the earlier dark-theme pass. Missing/invalid-resource construction checks and the real invalid-resource manual fallback also pass, with controls usable (depends on T007)

**Checkpoint**: User Stories 1 AND 2 implementations are complete; remaining manual and packaging validation is tracked in T005, T008 and T010.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Version bump and end-to-end validation across both stories.

- [x] T009 [P] Bump version 1.2.0 → 1.3.0 (MINOR, constitution VI) in root `meson.build` (`version:`) and `snap/snapcraft.yaml` (`version:`) (research.md R-05)
- [ ] T010 Complete the full `quickstart.md` validation end-to-end: builds, regressions, staged install, package contents, startup/D-Bus checks, firewall checks and all observable IHM scenarios **PASS**. Remaining: scenario 1 title-bar icon is not observable in the current environment (T005), and hosted release CI must be observed on the next tag.
- [x] T011 Create `assets/oxymot-icon-512.png` as a pre-resized derivative of the existing 1024×1024 master and install it under `icons/hicolor/512x512/apps` for local, Snap and Flatpak builds; update the spec artifacts for Flatpak's 512×512 raster-icon limit (packaging build verification remains tracked in T010)
- [x] T012 Install `gschemas.compiled` from the `oxymot-gschemas` `custom_target` instead of relying only on `post_install`, so Snap/Flatpak builds using `DESTDIR` contain the schema required by `Settings()`; retain post-install icon/desktop cache refreshes for real installs
- [x] T013 Declare the `org.oxymot.App` session D-Bus slot in `snap/snapcraft.yaml` so strict-confinement AppArmor policy allows `GApplication` to register its application ID and preserves single-instance behavior
- [x] T014 Migrate the Flatpak manifest, local runtimes and release CI image from end-of-life GNOME 48 to GNOME 51; verify the local build, installation, startup and bundle
- [x] T015 Remove the ELF-audited unused `libcolordprivate.so.2` and `libdconf.so.1` during Snap `override-prime`; verify lint is clean and the cleaned Snap still starts with its GSettings backend intact
- [x] T016 Add and enable the idempotent `packaging/lxd-docker-forward.service` unit with `PartOf=docker.service`; verify active/enabled state and that restarting the service does not duplicate firewall rules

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

Not applicable beyond the pairs noted above: the feature is small (16 tasks) and US1/US2 share `data/meson.build`; a single developer executing sequentially in priority order is the expected mode.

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

- **T002 baseline & regression**: `meson setup build --reconfigure && meson compile -C build && meson test -C build --print-errorlogs` — 16/16 suites pass, before and after the changes.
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

---

## Validation Record (2026-12-30, remediation session)

- **Fallback implementation**: `StartingPage` now uses `GLib.resources_lookup_data` → `Gdk.Texture.from_bytes` → `Gtk.Picture.for_paintable`, making lookup and decoding failures catchable. A temporary, ignored widget harness under `build/` exercised the real `StartingPage` with three resource bundles:
  - normal logo: **PASS** — `pictures=1`, `fallback_titles=0`, `direct_children=5`;
  - missing logo resource: **PASS** — `pictures=0`, `fallback_titles=1`, `direct_children=5`;
  - invalid logo image: **PASS** — `pictures=0`, `fallback_titles=1`, `direct_children=5`.
  These are construction smoke checks, not a replacement for manual scenario 9 or the other open IHM scenarios.
- **Build/regression**: `meson setup build --reconfigure && meson compile -C build && meson test -C build --print-errorlogs` — **PASS**, 16/16 suites.
- **Staged install**: `/tmp/oxymot-stage-20261230-6V2Knz` contains both icon files and `share/applications/org.oxymot.App.desktop`; `desktop-file-validate` **PASS**; generated keys are `Exec=/usr/local/bin/oxymot` and `Icon=org.oxymot.App`. Meson skipped `post_install` scripts because `DESTDIR` was set, so schema/cache post-install behavior and Snap/Flatpak packages remain unvalidated.
- **Still open at that checkpoint**: manual scenarios 1–3, 6, 7, light-theme portion of 8 and manual 9 (T005/T008); packaging remediation and in-sandbox scenarios 1–4 were still pending (T010).

---

## Packaging Validation Record (2026-12-30)

- **Prerequisites installed**: Snapcraft 9.3.0, LXD 6.10 with automatic storage/network initialization, Flatpak 1.16.6, flatpak-builder 1.4.8, Flathub user remote, and GNOME 48 Platform/Sdk user runtimes.
- **Raster icon**: `assets/oxymot-icon-512.png` was derived from the existing 1024×1024 master and visually checked. Final staged install `/tmp/oxymot-stage-final-4ImH6W`, Flatpak and Snap all contain the 512×512 PNG under `icons/hicolor/512x512/apps` plus the scalable SVG. Flatpak export accepts it.
- **GSettings**: the `oxymot-gschemas` `custom_target` builds and installs `gschemas.compiled`. The final staged install, Flatpak and Snap archives contain it, and `gsettings list-schemas` finds `org.oxymot`.
- **Regression**: final Meson build and test run — **PASS**, 16/16 suites; `desktop-file-validate` — **PASS**.
- **Flatpak**: build, export and user installation — **PASS**, commit `0202a6c9d21c1ba69b9895cdf6d50484a922c6b5c1cd4ded7f301bc869d5371f`. `oxymot.flatpak` bundle generated (about 1.2 MiB). Final startup smoke check — **PASS**; session D-Bus `NameHasOwner org.oxymot.App` returned `true`. Warning: GNOME 48 and its Freedesktop 24.08 dependencies are end-of-life; runtime migration remains open before public release.
- **Snap**: `snapcraft pack --use-lxd` — **PASS**, producing `oxymot_1.3.0_amd64.snap` (about 21 MiB). Archive contains the compiled schema, 512×512 PNG, SVG and desktop entry. The first temporary installation exposed an AppArmor D-Bus denial; T013 added the session slot. Final startup smoke check — **PASS**, with `NameHasOwner org.oxymot.App` returning `true` and no error output. The test Snap was removed; snapd retained an automatic data snapshot. Non-fatal lint warnings remain for unused `libcolordprivate.so.2` and `libdconf.so.1`.
- **LXD/Docker network**: two initial Snap builds failed because outbound connections from the container timed out. Docker's `FORWARD` policy was `DROP` without `lxdbr0` allowances. Temporary `DOCKER-USER` ACCEPT rules for input/output on `lxdbr0` restored HTTPS and the final build passed. The rules remain active for the current firewall session and are documented in `quickstart.md`; persistence after reboot is not configured.
- **Still open at that checkpoint**: full manual scenarios and in-sandbox scenarios 1–4 (T005/T008/T010), Snap lint cleanup, firewall persistence, and supported Flatpak runtime migration.

---

## Hardening Validation Record (2026-12-30)

- **GNOME 51 migration**: `packaging/flatpak/org.oxymot.App.json` and `.github/workflows/release.yml` now target GNOME 51; the `gnome-51` CI image manifest was verified to exist. GNOME 51 Platform/Sdk user runtimes are installed. Local build/export/install — **PASS**, commit `71d0ef6fb8363f2af401df0079af6b509915bf916cfab752c946b7b2ad0b7956`; startup and D-Bus ownership — **PASS**, with no end-of-life warning. `oxymot.flatpak` was regenerated (SHA-256 `19dba69473005579a6e5ed658bee53ad7a86f0884d10f1a995f547056b924f2a`). Hosted release CI remains to be observed on the next tag.
- **Snap lint cleanup**: `override-prime` removes only `libcolordprivate.so.2` and `libdconf.so.1` after an ELF audit found no consumers. Rebuild — **PASS**, with no library lint warnings. The archive still contains `libdconfsettings.so`, `dconf-service`, `gschemas.compiled` and the 512×512 icon; the flagged libraries are absent. Temporary installation and startup/D-Bus smoke check — **PASS**; the test Snap was removed.
- **Persistent firewall**: `packaging/lxd-docker-forward.service` passes `systemd-analyze verify`, is installed at `/etc/systemd/system/lxd-docker-forward.service`, and is **enabled/active**. It has `PartOf=docker.service`; an actual Docker daemon restart was performed with no running containers, after which both services remained active and exactly one input/output `lxdbr0` ACCEPT rule remained. HTTPS from the LXD container returned HTTP 200 after the restart.
- **Still open at that checkpoint**: full manual IHM and in-sandbox scenarios (T005/T008/T010) and hosted release CI observation on the next tag.

---

## Guided IHM Validation Record (2026-12-30)

- **Flatpak GNOME 51**: scenario 2 (launcher icon) and scenario 3 (dock/task switcher icon) — **PASS** by user observation. Scenario 4 (logo without duplicate text), scenario 5 (controls visible/operable), scenario 6 (minimum-size proportional scaling), scenario 7 (logo after round end and Back to start), and light-theme scenario 8 — **PASS** by user observation. Scenario 1 is **not observable** because the environment shows no title bar.
- **Fallback scenario 9**: a local build was launched with `G_RESOURCE_OVERLAYS` pointing the logo to an intentionally invalid PNG and an in-memory GSettings backend. User confirmed the « OXYMOT » text fallback and usable controls — **PASS**. The temporary invalid resource was removed after the test.
- **Cleaned Snap**: scenarios 2, 3 and 4 — **PASS** by user observation; scenario 1 is likewise **not observable** because no title bar is shown. For GSettings regression coverage after removing `libdconf.so.1`, the user selected **English** and **Word length = 8**, quit and relaunched the Snap, then confirmed both values persisted — **PASS**. The test Snap was removed.
- **Docker restart persistence**: Docker was restarted with no running containers. `docker.service` and `lxd-docker-forward.service` remained active, exactly one input/output `lxdbr0` rule remained, and HTTPS from LXD returned HTTP 200 — **PASS**.
- **Remaining validation limits**: title-bar scenario 1 requires an environment with a title bar or an equivalent window-icon inspection (T005). Hosted release CI remains to be observed on the next tag (T010 and `specs/006-git-init-pipeline/tasks.md` T015).
