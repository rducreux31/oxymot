# Feature Specification: Initialisation Git & Pipeline CI

**Feature Branch**: `006-git-init-pipeline`

**Created**: 2026-12-29

**Status**: Draft

**Input**: User description: "initier un projet git et mettre en place un pipeline"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Initialiser le dépôt Git (Priority: P1)

En tant que développeur du projet Oxymot2, je veux que le projet soit versionné dans un dépôt Git afin de pouvoir suivre l'historique des changements, travailler par branches et collaborer.

**Why this priority**: Sans versionnement, aucun suivi d'historique ni collaboration n'est possible. C'est le prérequis fondamental de tout le reste (pipeline, revues, releases).

**Independent Test**: Peut être testé en vérifiant que le répertoire du projet est un dépôt Git fonctionnel : historique de commits visible, branches créables, `.gitignore` 적절 filtrant les artefacts de build.

**Acceptance Scenarios**:

1. **Given** un répertoire projet non versionné, **When** l'initialisation Git est effectuée, **Then** le projet devient un dépôt Git avec un commit initial contenant les sources existantes.
2. **Given** le dépôt initialisé, **When** un build Meson est lancé, **Then** les artefacts générés (`build/`, fichiers compilés) n'apparaissent pas comme fichiers suivis grâce au `.gitignore`.
3. **Given** le dépôt initialisé, **When** je consulte l'historique, **Then** je vois un commit initial cohérent avec un message descriptif.

---

### User Story 2 - Exécuter un pipeline de vérification automatique (Priority: P2)

En tant que développeur, je veux qu'à chaque changement poussé sur le dépôt, un pipeline s'exécute automatiquement pour compiler le projet et lancer les tests, afin de détecter immédiatement toute régression.

**Why this priority**: Le pipeline automatise la vérification de la qualité (build + tests). C'est la valeur principale attendue d'une « mise en place d'un pipeline ».

**Independent Test**: Peut être testé en poussant un commit et en observant que le pipeline se déclenche, compile le projet et exécute la suite de tests avec un résultat visible (succès/échec).

**Acceptance Scenarios**:

1. **Given** un pipeline configuré, **When** un commit est poussé sur la branche principale, **Then** le pipeline compile le projet sans erreur.
2. **Given** un pipeline configuré, **When** le build réussit, **Then** la suite de tests automatisés est exécutée et le résultat est rapporté.
3. **Given** un commit qui casse la compilation ou un test, **When** le pipeline s'exécute, **Then** le pipeline échoue et le développeur est notifié du résultat.

---

### User Story 3 - Publier les paquets de distribution (Priority: P3)

En tant que mainteneur, je veux que le pipeline produise les paquets Snap et Flatpak de l'application afin de faciliter la distribution auprès des utilisateurs, conformément à la constitution du projet.

**Why this priority**: La constitution exige la distribution Snap et Flatpak, mais l'automatisation de la publication peut être livrée dans un second temps après le build/test de base.

**Independent Test**: Peut être testé en déclenchant le pipeline et en vérifiant que les artefacts Snap et Flatpak sont produits et téléchargeables.

**Acceptance Scenarios**:

1. **Given** un pipeline avec packaging, **When** le build et les tests réussissent sur un tag de version, **Then** les paquets Snap et Flatpak sont générés.
2. **Given** des paquets générés, **When** le pipeline se termine, **Then** les paquets sont disponibles en téléchargement comme artefacts.

---

### Edge Cases

- Que se passe-t-il si le dépôt distant n'existe pas encore lors de la configuration du pipeline ?
- Comment le pipeline gère-t-il les échecs de tests intermittents (tests flaky) ?
- Que se passe-t-il si les secrets nécessaires à la publication (tokens, clés de signature) sont absents ?
- Comment gérer les builds sur des branches autres que la branche principale ?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Le projet DOIT être initialisé comme dépôt Git avec un commit initial contenant l'ensemble des sources existantes.
- **FR-002**: Un fichier `.gitignore` DOIT exclure les artefacts de build (répertoire `build/`, fichiers objets, fichiers générés) du suivi Git.
- **FR-003**: Un pipeline d'intégration continue DOIT être configuré sur GitHub Actions pour se déclencher automatiquement à chaque push sur le dépôt GitHub.
- **FR-004**: Le pipeline DOIT compiler le projet (build Meson/Vala) à chaque exécution.
- **FR-005**: Le pipeline DOIT exécuter la suite de tests automatisés après un build réussi.
- **FR-006**: Le pipeline DOIT rapporter clairement le résultat (succès/échec) de chaque étape au développeur.
- **FR-007**: Le pipeline DOIT produire les paquets de distribution Snap et Flatpak lors des builds de release (tags de version) et les rendre disponibles en téléchargement comme artefacts. La publication automatique sur les stores (Snap Store, Flathub) est hors scope ; elle reste manuelle.
- **FR-008**: Le versionnement DOIT suivre le format MAJOR.MINOR.BUILD défini par la constitution du projet.

### Key Entities

- **Dépôt Git** : Le dépôt versionné contenant les sources, l'historique des commits et les branches.
- **Pipeline CI** : La chaîne d'automatisation exécutant build, tests et packaging à chaque changement.
- **Artefact de build** : Résultat produit par le pipeline (binaire compilé, paquet Snap, paquet Flatpak).
- **Tag de version** : Repère Git au format MAJOR.MINOR.BUILD déclenchant une release.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Le projet est un dépôt Git fonctionnel : un développeur peut cloner, committer et pousser en moins de 5 minutes après l'initialisation.
- **SC-002**: 100 % des artefacts de build sont exclus du suivi Git (vérifiable par `git status` propre après un build).
- **SC-003**: Le pipeline s'exécute automatiquement à chaque push avec un taux de déclenchement de 100 %.
- **SC-004**: Le pipeline détecte les régressions : un commit cassant le build ou un test produit un échec de pipeline dans 100 % des cas.
- **SC-005**: Le temps de retour du pipeline (du push au résultat) est inférieur à 10 minutes pour un changement typique.
- **SC-006**: Les paquets Snap et Flatpak sont générés avec succès pour chaque tag de version release.

## Assumptions

- Le projet utilise Meson comme système de build et Vala comme langage (existant, confirmé par `meson.build`).
- La suite de tests automatisés existe déjà dans le répertoire `tests/` et est exécutable via Meson.
- La constitution du projet (version 2.0.0) s'applique : distribution Snap + Flatpak obligatoire, versionnement MAJOR.MINOR.BUILD.
- Un dépôt distant GitHub sera utilisé pour héberger le projet et exécuter le pipeline via GitHub Actions.
- La publication des paquets sur les stores (Snap Store, Flathub) reste manuelle ; seul le génération des artefacts est automatisée.
- Les secrets éventuels (tokens de publication) seront gérés via les mécanismes de secrets de GitHub Actions si la publication automatisée est ajoutée ultérieurement.
