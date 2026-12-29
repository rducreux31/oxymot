# Data Model — Initialisation Git & Pipeline CI

**Feature**: `006-git-init-pipeline` | **Date**: 2026-12-29

Cette feature ne manipule pas de données applicatives persistantes. Le « modèle de données » couvre les entités de configuration et les artefacts du système de build/CI. Les validation rules proviennent des exigences FR-001 à FR-008 de [spec.md](./spec.md).

## Entités

### 1. Dépôt Git

Représente le projet versionné.

| Champ | Description | Règle de validation |
|-------|-------------|---------------------|
| `branche_initiale` | Branche créée à l'init | DOIT être `main` (FR-001, R-005) |
| `commit_initial` | Premier commit | DOIT contenir toutes les sources existantes (FR-001) |
| `gitignore` | Fichier d'exclusions | DOIT exclure `build/`, `*.o`, `*.c`/`*.h` générés, `*.snap`, caches éditeurs (FR-002) ; vérifié par `git status` propre après build (SC-002) |
| `remote` | Dépôt distant GitHub | DOIT être configuré pour permettre les push déclenchant les pipelines (FR-003) |

### 2. Workflow CI (`ci.yml`)

Pipeline de vérification continue.

| Champ | Description | Règle de validation |
|-------|-------------|---------------------|
| `declencheurs` | Événements Git | DOIT inclure `push` (toutes branches) et `pull_request` (FR-003) |
| `etapes` | Séquence d'exécution | DOIT être : checkout → installation dépendances → `meson setup` → `meson compile` → `meson test` (FR-004, FR-005) |
| `resultat` | Statut du run | DOIT être clairement succès/échec visible dans l'interface GitHub (FR-006) |
| `duree_cible` | Temps de retour | DOIT être < 10 minutes (SC-005) |

**Transitions d'état** : `déclenché → en_cours → succès | échec`. Tout échec de build ou de test DOIT mener à l'état `échec` (SC-004).

### 3. Workflow Release (`release.yml`)

Pipeline de packaging sur tag de version.

| Champ | Description | Règle de validation |
|-------|-------------|---------------------|
| `declencheur` | Événement Git | DOIT être le push d'un tag `v*.*.*` correspondant à MAJOR.MINOR.BUILD (FR-007, FR-008, R-004) |
| `etapes` | Séquence d'exécution | DOIT inclure les étapes du workflow CI puis les jobs packaging Snap et Flatpak |
| `artefact_snap` | Paquet Snap produit | DOIT être généré via `snapcore/action-build@v1` depuis `packaging/snap/snapcraft.yaml` et uploadé via `actions/upload-artifact@v4` (FR-007, R-001, R-006) |
| `artefact_flatpak` | Bundle Flatpak produit | DOIT être généré via `flatpak/flatpak-github-actions/flatpak-builder@v6` (image `gnome-48`) depuis `packaging/flatpak/org.oxymot.json` et uploadé en artefact (FR-007, R-002, R-006) |
| `publication_store` | Publication Snap Store / Flathub | HORS SCOPE — DOIT rester manuelle (décision utilisateur) |

**Transitions d'état** : `déclenché → build/test → packaging → succès (artefacts disponibles) | échec`. L'échec des tests DOIT empêcher l'étape packaging.

### 4. Tag de version

Repère Git déclenchant une release.

| Champ | Description | Règle de validation |
|-------|-------------|---------------------|
| `format` | Nom du tag | DOIT suivre `vMAJOR.MINOR.BUILD` (ex. `v1.2.0`), aligné sur la version `meson.build` et la constitution VI (FR-008) |

### 5. Artefact de build

Fichier produit par le pipeline, téléchargeable depuis le run GitHub Actions.

| Champ | Description | Règle de validation |
|-------|-------------|---------------------|
| `type` | Format | `snap` ou `flatpak` |
| `source` | Manifeste utilisé | `packaging/snap/snapcraft.yaml` ou `packaging/flatpak/org.oxymot.json` |
| `disponibilite` | Accès | Téléchargeable depuis la page du run de release (SC-006) |

## Relations

```text
Dépôt Git ──<push>──> Workflow CI ──<succès sur tag v*.*.*>──> Workflow Release
    │                                                        │
    └──<contient>── Tag de version ──<déclenche>──┘          ├──> Artefact Snap
                                                             └──> Artefact Flatpak
```

## Contracts

Pas de répertoire `contracts/` : feature d'infrastructure interne sans interface exposée à des utilisateurs ou systèmes externes. Les « contrats » ci-dessus (champs + règles de validation des workflows) constituent la référence de validation, exploitée par [quickstart.md](./quickstart.md).
