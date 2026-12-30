---

description: "Task list for feature: Initialisation Git & Pipeline CI"
---

# Tasks: Initialisation Git & Pipeline CI

**Input**: Design documents from `/specs/006-git-init-pipeline/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md

**Tests**: No TDD test tasks — the feature specification does not request automated test authoring. Each user story phase includes a **validation task** derived from `quickstart.md` scenarios instead.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Single project**: `.github/workflows/`, `packaging/`, `.gitignore` at repository root (`/home/rducreux/Projects/oxymot2/`)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [X] T001 Create `.github/workflows/` directory at repository root per plan.md project structure

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Verify the existing build/test baseline that ALL pipeline stories depend on

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T002 Verify local baseline: run `meson setup build && meson compile -C build && meson test -C build` at repository root and confirm all tests pass (prerequisite for FR-004/FR-005; aligns with `tests/meson.build` documented command)

**Checkpoint**: Local build and tests green — pipeline stories can now begin

---

## Phase 3: User Story 1 - Initialiser le dépôt Git (Priority: P1) 🎯 MVP

**Goal**: Le projet Oxymot2 est versionné dans un dépôt Git (branche `main`, commit initial, `.gitignore` efficace) et poussé sur un dépôt distant GitHub.

**Independent Test**: `git log --oneline` montre le commit initial ; après un build local, `git status` est propre ; le dépôt GitHub distant contient les sources sans artefacts (quickstart.md Scénario 1, SC-001, SC-002).

### Implementation for User Story 1

- [X] T003 [US1] Initialize Git repository at `/home/rducreux/Projects/oxymot2/` with initial branch `main` (cite: data-model.md `Dépôt Git.branche_initiale`), verify `.gitignore` covers `build/`, `*.o`, generated `*.c`/`*.h`, `*.snap` (cite: data-model.md `Dépôt Git.gitignore`, FR-002), and create the initial commit containing all existing sources (cite: data-model.md `Dépôt Git.commit_initial`, FR-001)
- [X] T004 [US1] Create the remote repository on GitHub, add it as `origin` at `/home/rducreux/Projects/oxymot2/` (cite: data-model.md `Dépôt Git.remote`, FR-003 prerequisite), and push `main`
- [X] T005 [US1] Validate US1 per quickstart.md Scénario 1: run a local build then confirm `git status` is clean (SC-002) and the GitHub remote shows sources only

**Checkpoint**: User Story 1 fully functional — project versioned locally and on GitHub (MVP)

---

## Phase 4: User Story 2 - Pipeline de vérification automatique (Priority: P2)

**Goal**: À chaque push ou pull request, GitHub Actions compile le projet et exécute les tests, avec un résultat clairement visible.

**Independent Test**: Pousser un commit déclenche automatiquement un run vert ; un commit cassant un test produit un run rouge (quickstart.md Scénario 2, SC-003, SC-004, SC-005).

### Implementation for User Story 2

- [X] T006 [US2] Create `.github/workflows/ci.yml`: triggers on `push` (all branches) and `pull_request` (cite: data-model.md `Workflow CI.declencheurs`, FR-003, research.md R-004); steps: `actions/checkout@v4`, apt install of `meson valac libglib2.0-dev libgtk-4-dev libadwaita-1-dev` (research.md R-003), `meson setup build`, `meson compile -C build` (FR-004), `meson test -C build` (FR-005, cite: data-model.md `Workflow CI.etapes`)
- [X] T007 [US2] Push `.github/workflows/ci.yml` and validate US2 per quickstart.md Scénario 2: green run on `main` (SC-003), visible success/failure result (FR-006, cite: data-model.md `Workflow CI.resultat`), duration < 10 minutes (SC-005, cite: data-model.md `Workflow CI.duree_cible`)
- [X] T008 [US2] Negative validation: push a temporary commit breaking a test, confirm the pipeline fails (SC-004, cite: data-model.md `Workflow CI` state transition `en_cours → échec`), then revert

**Checkpoint**: User Stories 1 AND 2 both work independently — CI verte sur chaque push

---

## Phase 5: User Story 3 - Publier les paquets de distribution (Priority: P3)

**Goal**: Sur tag de version `v*.*.*`, le pipeline produit les paquets Snap et Flatpak téléchargeables en artefacts (publication store manuelle, hors scope).

**Independent Test**: Pousser le tag `v1.2.0` déclenche le workflow Release ; les artefacts `.snap` et `.flatpak` sont téléchargeables depuis le run (quickstart.md Scénario 3, SC-006).

### Implementation for User Story 3

- [X] T009 [US3] Create `.github/workflows/release.yml` with trigger on pushed tags `v*.*.*` (cite: data-model.md `Workflow Release.declencheur` and `Tag de version.format`, FR-007, FR-008, research.md R-004); reuse the CI build/test steps as first jobs so packaging only runs on green tests (cite: data-model.md `Workflow Release` state transition `build/test → packaging`)
- [X] T010 [US3] Add the Snap packaging job to `.github/workflows/release.yml`: `snapcore/action-build@v1` building from `snap/snapcraft.yaml`, then `actions/upload-artifact@v4` for the `.snap` (cite: data-model.md `Workflow Release.artefact_snap`, research.md R-001, R-006)
- [X] T011 [US3] Add the Flatpak packaging job to `.github/workflows/release.yml`: job container `ghcr.io/flathub-infra/flatpak-github-actions:gnome-48` with `options: --privileged`, `flatpak/flatpak-github-actions/flatpak-builder@v6` with `manifest-path: packaging/flatpak/org.oxymot.App.json`, then `actions/upload-artifact@v4` for the `.flatpak` bundle (cite: data-model.md `Workflow Release.artefact_flatpak`, research.md R-002, R-006)
- [X] T012 [US3] Validate US3 per quickstart.md Scénario 3: confirm `meson.build` version (currently `1.2.0`), create and push tag `v1.2.0`, verify the Release run succeeds and both artifacts are downloadable (SC-006, cite: data-model.md `Artefact de build.disponibilite`); confirm no store publication step exists (cite: data-model.md `Workflow Release.publication_store` — hors scope)

**Checkpoint**: All user stories independently functional — release automatisée jusqu'aux artefacts

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [X] T013 [P] Update `README.md` at repository root: document the CI/release pipelines, how to read run results, and the manual store publication process; optionally add the GitHub Actions status badge
- [X] T014 Run full end-to-end validation per `specs/006-git-init-pipeline/quickstart.md` (all 3 scenarios + troubleshooting table) and record results
- [ ] T015 Observe the hosted Release workflow on the next tag after the GNOME 51 migration; verify the `gnome-51` job and both downloadable artifacts (local GNOME 51 build and image manifest already validated on 2026-12-30)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion
  - Must proceed sequentially here: US1 (git init + remote) → US2 (CI needs the remote) → US3 (release needs CI steps)
- **Polish (Phase 6)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Requires US1 complete (T004: remote `origin` must exist for Actions to run)
- **User Story 3 (P3)**: Requires US2 complete (reuses CI build/test steps in `release.yml`)

### Within Each User Story

- Implementation tasks before validation tasks
- Story complete (validation green) before moving to next priority

### Parallel Opportunities

- T013 (README) can run in parallel with T014 (final validation) — different files
- No other parallel opportunities: all tasks touch the repository root state or the same workflow files, and stories are sequentially dependent

---

## Parallel Example: Polish Phase

```bash
# Launch together (different files, no dependencies):
Task: "Update README.md with pipeline documentation and badge"
Task: "Run full end-to-end validation per quickstart.md"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001)
2. Complete Phase 2: Foundational (T002)
3. Complete Phase 3: User Story 1 (T003–T005)
4. **STOP and VALIDATE**: `git status` clean after build, remote GitHub populated
5. Deploy/demo if ready — the project is now versioned (MVP!)

### Incremental Delivery

1. Setup + Foundational → Baseline verte locale
2. Add User Story 1 → Validate independently → MVP (dépôt versionné)
3. Add User Story 2 → Validate independently → CI automatique sur chaque push
4. Add User Story 3 → Validate independently → Paquets Snap/Flatpak sur tag
5. Each story adds value without breaking previous stories

### Sequential Strategy (single developer)

This feature is inherently sequential (git init → remote → CI → release). Execute phases in order, committing after each task or logical group, and stop at each checkpoint to validate the story independently.

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story is independently completable and testable via its validation task
- Commit after each task or logical group (dogfooding the new Git repository from T003 onward)
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
- data-model.md citations use the format `Entity.field` and are the canonical source for constraints — do not duplicate constraint prose in task descriptions
