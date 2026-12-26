# WLD-05 — Zones d'exploration
- **Agent** : World
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : WLD-01, QST-01
- **Périmètre** : scenes/world/zones/; scripts/world/zones/
- **Branche** : feat/wld-05-<slug>

## Objectif
Créer des zones réutilisables qui émettent entrée/sortie.

## Critères d'acceptation

- [ ] Zone a ID persistant et limites visibles si nécessaire.
- [ ] Entrée/sortie signaux sans répétition par frame.
- [ ] Objectifs restent possibles et événements rejouables.

## Tests à fournir
Entrer/sortir deux fois, test limites et chargement.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
