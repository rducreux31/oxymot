# Quickstart — Validation de l'initialisation Git & Pipeline CI

**Feature**: `006-git-init-pipeline` | **Date**: 2026-12-29

Guide de validation de bout en bout. Chaque scénario correspond à des critères de succès de [spec.md](./spec.md) et aux règles de [data-model.md](./data-model.md). Les détails d'implémentation (contenu exact des workflows) appartiennent à `tasks.md`.

## Prérequis

- Projet Oxymot2 compilable localement : `meson setup build && meson compile -C build && meson test -C build` réussissent.
- Un compte GitHub avec droits de création de dépôt.
- Git installé et identité configurée (`user.name`, `user.email`).

## Scénario 1 — Initialisation du dépôt Git (US-1, SC-001, SC-002)

1. À la racine du projet, initialiser le dépôt : branche initiale `main`, commit initial de toutes les sources.
2. Vérifier : `git log --oneline` affiche le commit initial ; `git status` est propre.
3. Lancer un build local : `meson setup build && meson compile -C build`.
4. Vérifier : `git status` reste propre — aucun artefact de build n'apparaît (SC-002).
5. Créer le dépôt distant sur GitHub, ajouter le remote `origin`, pousser `main`.

**Résultat attendu** : le dépôt GitHub contient les sources, aucune trace de `build/` ni de fichiers compilés.

## Scénario 2 — Pipeline CI sur push (US-2, SC-003, SC-004, SC-005)

1. Pousser un commit sur `main` (ou ouvrir une pull request).
2. Observer l'onglet « Actions » du dépôt GitHub : un run du workflow CI démarre automatiquement (SC-003).
3. Vérifier que le run enchaîne : checkout → dépendances → build Meson → tests.
4. Vérifier que le résultat (succès/échec) est clairement visible et que la durée totale est < 10 minutes (SC-005).
5. **Test négatif** : pousser temporairement un commit qui casse un test (ou la compilation), vérifier que le pipeline échoue (SC-004), puis revert.

**Résultat attendu** : succès sur code sain, échec visible sur code cassé, dans les deux cas sans intervention manuelle.

## Scénario 3 — Packaging sur tag de version (US-3, SC-006)

1. S'assurer que la version dans `meson.build` est celle voulue (ex. `1.2.0`).
2. Créer et pousser le tag correspondant : `git tag v1.2.0 && git push origin v1.2.0`.
3. Observer le run du workflow Release dans l'onglet « Actions ».
4. Vérifier que le run exécute build + tests puis les jobs packaging Snap et Flatpak.
5. Depuis la page du run réussi, télécharger les artefacts `.snap` et `.flatpak` (SC-006).
6. **Validation optionnelle locale** : installer le snap (`sudo snap install --dangerous oxymot_*.snap`) ou le bundle Flatpak et lancer le jeu pour vérifier qu'il démarre.

**Résultat attendu** : les deux paquets sont générés et téléchargeables ; la publication sur les stores reste manuelle (hors scope).

## Dépannage

| Symptôme | Piste |
|----------|-------|
| Le workflow CI ne se déclenche pas | Vérifier que `.github/workflows/ci.yml` est bien poussé sur la branche par défaut et que la syntaxe YAML est valide |
| Échec à l'étape d'installation des dépendances | Vérifier les noms de paquets apt par rapport à `packaging/snap/snapcraft.yaml` |
| Échec du build Flatpak | Vérifier que l'image container `gnome-48` correspond au `runtime-version` de `packaging/flatpak/org.oxymot.json` |
| Échec du build Snap | Vérifier les logs LXD/snapcraft du step `snapcore/action-build` |
| Pipeline trop lent (> 10 min) | Envisager un cache de dépendances (réévaluation documentée dans research.md R-003) |
