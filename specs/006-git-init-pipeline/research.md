# Research — Initialisation Git & Pipeline CI

**Feature**: `006-git-init-pipeline` | **Date**: 2026-12-29

## R-001 : Action GitHub pour builder un paquet Snap

- **Decision**: Utiliser `snapcore/action-build@v1` (action officielle Snapcore/Canonical).
- **Rationale**: L'action installe et configure automatiquement LXD et Snapcraft sur le runner, puis construit le snap défini par `snap/snapcraft.yaml` et expose le chemin du `.snap` produit en output. C'est la méthode maintenue et documentée par Canonical ; elle évite d'écrire une installation manuelle de snapd/LXD, fragile sur les runners hébergés. La publication (`snapcore/action-publish`) n'est pas utilisée (hors scope).
- **Alternatives considered**:
  - Installation manuelle de snapcraft via `sudo snap install snapcraft --classic` : rejetée car le build en confinement strict nécessite LXD configuré, fastidieux et cassant à maintenir.
  - Build Snap en local uniquement : rejeté car contredit l'objectif d'automatisation (US-3).

## R-002 : Action GitHub pour builder un paquet Flatpak

- **Decision**: Utiliser `flatpak/flatpak-github-actions/flatpak-builder@v6` dans le container `ghcr.io/flathub-infra/flatpak-github-actions:gnome-48` (options `--privileged`), avec `manifest-path: packaging/flatpak/org.oxymot.App.json` et production d'un bundle `.flatpak` uploadé en artefact.
- **Rationale**: Les images container officielles Flathub embarquent `flatpak-builder` et les runtimes GNOME pré-installés. Le manifeste du projet cible `org.gnome.Platform` **48** (`packaging/flatpak/org.oxymot.App.json`), donc l'image `gnome-48` est alignée. C'est la méthode recommandée par la documentation Flathub pour les auteurs d'applications.
- **Alternatives considered**:
  - Installer flatpak/flatpak-builder à la main sur `ubuntu-latest` : rejeté car il faudrait installer manuellement le runtime GNOME 48 et le SDK, long et fragile.
  - Image `gnome-47` ou autre version : rejetée car désalignée avec le runtime-version 48 du manifeste.
- **Amendement 2026-12-30** : le runtime 48 étant en fin de support, le manifeste et le workflow cible désormais GNOME **51** et l'image `gnome-51`. L'existence de l'image CI et le build local GNOME 51 ont été validés ; l'observation du workflow hébergé reste à faire sur le prochain tag.

## R-003 : Environnement du job build + tests (Vala/Meson/GTK4)

- **Decision**: Runner `ubuntu-latest` avec installation des paquets de build via `apt` : `meson`, `valac`, `libglib2.0-dev`, `libgtk-4-dev`, `libadwaita-1-dev` (liste alignée sur les `build-packages` de `snap/snapcraft.yaml`). Étapes : `meson setup build` puis `meson compile -C build` puis `meson test -C build`.
- **Rationale**: `ubuntu-latest` (24.04 au moment de la rédaction) fournit GTK4 et libadwaita en versions suffisantes pour le projet. Réutiliser les mêmes dépendances que le packaging Snap garantit la cohérence entre CI et packaging. `meson test -C build` est la commande de test documentée dans `tests/meson.build`.
- **Alternatives considered**:
  - Container GNOME dédié pour le job build/test : rejeté par souci de simplicité (principe VII) — le runner Ubuntu standard suffit.
  - Cache de dépendances apt : non nécessaire au démarrage, à réévaluer si SC-005 (< 10 min) n'est pas atteint.

## R-004 : Stratégie de déclenchement des workflows

- **Decision**:
  - `ci.yml` : déclenché sur `push` (toutes branches) et `pull_request` — build + tests.
  - `release.yml` : déclenché sur `push` de tags au format `v*.*.*` (ex. `v1.2.0`) correspondant au versionnement MAJOR.MINOR.BUILD de la constitution — build + tests + packaging Snap et Flatpak en artefacts.
- **Rationale**: Séparer CI et release permet des déclencheurs et des permissions distincts, et évite de reconstruire les paquets à chaque push (principe VII, SC-005). Le préfixe `v` est la convention Git usuelle pour les tags de version.
- **Alternatives considered**:
  - Workflow unique avec conditions : rejeté car moins lisible et mélange les préoccupations CI/release.
  - Déclenchement release manuel (`workflow_dispatch`) : conservé comme possibilité mais le tag reste le déclencheur principal (traçabilité version ↔ tag Git).

## R-005 : Initialisation du dépôt Git

- **Decision**: `git init` avec branche initiale `main` (`git init -b main`), commit initial unique incluant toutes les sources existantes, message descriptif conventionnel (ex. « Initial commit: Oxymot2 v1.2.0 »). Vérification que le `.gitignore` existant couvre bien `build/`, `*.o`, `*.c` générés, `*.snap`, etc. (déjà le cas — à valider par `git status` après un build).
- **Rationale**: `main` est la branche par défaut standard sur GitHub. Le `.gitignore` existant est déjà complet pour un projet Meson/Vala ; la vérification par `git status` propre après build satisfait SC-002.
- **Alternatives considered**:
  - Branche `master` : rejetée au profit de `main` (convention GitHub actuelle).
  - Historique reconstruit/filteré : rejeté — pas d'historique existant, le projet n'a jamais été versionné.

## R-006 : Publication des artefacts

- **Decision**: Utiliser `actions/upload-artifact@v4` pour exposer le `.snap` et le bundle `.flatpak` comme artefacts téléchargeables sur le run de release. Rétention par défaut (90 jours) suffisante pour une distribution manuelle.
- **Rationale**: Satisfait FR-007 (génération + téléchargement) sans introduire de secrets ni de publication store (hors scope confirmé par l'utilisateur).
- **Alternatives considered**:
  - GitHub Releases avec fichiers attachés : bonne alternative, mais nécessite une étape supplémentaire de création de release ; à envisager lors de l'automatisation de la publication (future feature).
  - Publication Snap Store / Flathub : explicitement hors scope.
