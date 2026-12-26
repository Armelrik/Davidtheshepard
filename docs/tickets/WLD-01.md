# WLD-01 — Pâturages et carte 3D
- **Agent** : World
- **État initial** : Prototype livré (non validé humainement)
- **Dépendances** : CORE-01
- **Périmètre** : scripts/world/geometry.gd; scenes/world/; assets/models/
- **Branche** : feat/wld-01-<slug>

## Objectif
Convertir la carte primitive en lieu cohérent et accessible.

## Critères d'acceptation

- [ ] Enclos, arbres, eau et rochers lisibles et distincts.
- [ ] Sol et limites solides ; routes libres.
- [ ] Navmesh couvrant les trajets autorisés.

## Tests à fournir
Parcourir carte, inspecter collisions et navmesh ; capture.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
