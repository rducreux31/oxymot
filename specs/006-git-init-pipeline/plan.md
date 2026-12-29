# Implementation Plan: Initialisation Git & Pipeline CI

**Branch**: `006-git-init-pipeline` | **Date**: 2026-12-29 | **Spec**: [spec.md](./spec.md)

## Summary

Initialiser le projet Oxymot2 comme dépôt Git (commit initial, `.gitignore` vérifié) et mettre en place un pipeline GitHub Actions qui, à chaque push, compile le projet Vala/Meson et exécute la suite de tests ; sur tags de version MAJOR.MINOR.BUILD, le pipeline produit en plus les paquets Snap et Flatpak comme artefacts téléchargeables (publication sur stores manuelle, hors scope).

## Technical Context

**Language/Version**: Vala (projet existant), YAML pour les workflows GitHub Actions ; Meson >= 0.59 comme système de build

**Primary Dependencies**: GitHub Actions (`actions/checkout@v4`, `snapcore/action-build@v1`, `flatpak/flatpak-github-actions/flatpak-builder@v6`) ; outils de build existants : Meson, Valac, GLib/GTK4/libadwaita

**Storage**: N/A (pas de persistance de données applicative ; artefacts de build stockés via `actions/upload-artifact`)

**Testing**: Suite de tests existante basée sur GLib.Test, exécutée via `meson test -C build` (constitution III) ; validation du pipeline par push réel sur GitHub

**Target Platform**: Runners GitHub Actions `ubuntu-latest` (build/test) ; container `ghcr.io/flathub-infra/flatpak-github-actions:gnome-48` (build Flatpak, runtime GNOME 48 selon `packaging/flatpak/org.oxymot.App.json`) ; LXD via `snapcore/action-build` (build Snap, base core24)

**Project Type**: Application desktop GNOME existante + infrastructure CI (workflows `.github/workflows/`)

**Performance Goals**: Temps de retour pipeline < 10 minutes du push au résultat (SC-005)

**Constraints**: Constitution 2.0.0 — Vala uniquement, GNOME uniquement, distribution Snap + Flatpak obligatoire, versionnement MAJOR.MINOR.BUILD, tests automatisés pour la logique de jeu ; publication sur stores hors scope (génération d'artefacts uniquement)

**Scale/Scope**: Projet mono-dépôt de taille modeste (~quelques dizaines de fichiers sources) ; 3 user stories, 8 exigences fonctionnelles

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principe | État | Justification |
|----------|------|---------------|
| I. Library-First | ✅ Conforme | Aucune nouvelle bibliothèque applicative ; il s'agit d'infrastructure de build/CI |
| II. IHM-Only Game Interface | ✅ Conforme | Aucun mode CLI joueur ajouté ; les workflows CI ne constituent pas une interface de jeu |
| III. Test-First for Game Logic | ✅ Conforme | Aucune logique de jeu modifiée ; le pipeline exécute les tests existants via `meson test` |
| IV. Integration Testing | ✅ Conforme | Le pipeline automatise l'exécution des tests d'intégration existants |
| V. Observability | ✅ Conforme | Aucun changement au logging applicatif |
| VI. Versioning & Breaking Changes | ✅ Conforme | Le pipeline s'appuiera sur les tags MAJOR.MINOR.BUILD existants (version courante 1.2.0) ; aucun breaking change |
| VII. Simplicity | ✅ Conforme | Réutilisation d'actions GitHub officielles maintenues plutôt que scripts custom ; 2 workflows YAML seulement |
| Tech: Vala/GNOME | ✅ Conforme | Le pipeline compile le code Vala/GNOME existant, n'en ajoute pas dans un autre langage |
| Tech: Snap + Flatpak | ✅ Conforme | Les deux formats de paquets sont produits par le pipeline (US-3) |

**Gate result**: PASS — aucune violation, pas de justification de complexité requise.

## Project Structure

### Documentation (this feature)

```text
specs/006-git-init-pipeline/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Phase 1 output — SKIPPED (infrastructure purement interne, voir data-model.md)
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
.github/
└── workflows/
    ├── ci.yml               # NOUVEAU — build + tests à chaque push/PR (US-2)
    └── release.yml          # NOUVEAU — packaging Snap + Flatpak sur tags v*.*.* (US-3)

.gitignore                  # EXISTANT — à vérifier/compléter (FR-002)

meson.build                 # EXISTANT — inchangé
src/                        # EXISTANT — inchangé
tests/                      # EXISTANT — inchangé (unit/, integration/)
packaging/
├── flatpak/org.oxymot.App.json  # EXISTANT (id org.oxymot.App — Flatpak exige ≥ 2 points) — utilisé par release.yml
snap/
└── snapcraft.yaml          # DÉPLACÉ depuis packaging/snap/ (source: . — layout racine requis par snapcore/action-build)
```

**Structure Decision**: Option « single project » étendue avec un répertoire `.github/workflows/` à la racine. Aucun code applicatif n'est modifié : les seuls nouveaux fichiers sont les deux workflows GitHub Actions. Le dépôt Git est initialisé à la racine existante du projet.

## Complexity Tracking

Aucune violation de la constitution — section non applicable.

## Phase 0 — Research

Voir [research.md](./research.md). Toutes les inconnues techniques sont résolues :

- Actions officielles pour Snap (`snapcore/action-build@v1`) et Flatpak (`flatpak/flatpak-github-actions@v6`, image `gnome-48` alignée sur le runtime du manifeste)
- Image runner et dépendances Vala/GTK4 pour le job build/test
- Stratégie de déclenchement (push/PR pour CI, tags `v*.*.*` pour release)

## Phase 1 — Design

Voir [data-model.md](./data-model.md) et [quickstart.md](./quickstart.md).

**Contracts**: section `/contracts/` volontairement omise — cette feature est de l'infrastructure de build interne sans interface exposée à des utilisateurs ou systèmes externes (règle « Skip if project is purely internal »). Le « contrat » du pipeline (déclencheurs, artefacts produits) est documenté dans `data-model.md` et validable via `quickstart.md`.

**Constitution Check post-design**: PASS — le design n'introduit aucun écart (toujours 2 fichiers YAML, actions officielles, aucun changement au code applicatif).
