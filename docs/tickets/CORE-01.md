# CORE-01 — Fondations Godot 3D
- **Agent** : Core
- **État initial** : Prototype livré (non validé humainement)
- **Dépendances** : aucune
- **Périmètre** : project.godot; scripts/core/; scenes/world/ (intégrateur)
- **Branche** : feat/core-01-<slug>

## Objectif
Stabiliser la scène et la version du moteur.

## Critères d'acceptation

- [ ] Import et F5 ouvrent le chapitre sans erreur.
- [ ] Scènes et scripts distincts, renderer Compatibility.
- [ ] Le jeu démarre hors ligne sans téléchargement.

## Tests à fournir
Importer depuis un dossier frais ; boot 120 frames.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
