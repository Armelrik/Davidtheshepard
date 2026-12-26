# WLD-04 — Végétation et ressources
- **Agent** : World
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : WLD-01
- **Périmètre** : assets/models/; scripts/world/decoration.gd
- **Branche** : feat/wld-04-<slug>

## Objectif
Optimiser et varier végétation, rochers, terrain.

## Critères d'acceptation

- [ ] Placement déterministe par seed.
- [ ] Décor ne bloque pas zone mission ; collisions intentionnelles.
- [ ] Budget meshes/matériaux documenté.

## Tests à fournir
Comparer seed et FPS ; parcours autour objets.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
