# WLD-03 — Cycle jour/nuit
- **Agent** : World
- **État initial** : À faire (non validé humainement)
- **Dépendances** : WLD-01
- **Périmètre** : scripts/world/day_cycle.gd
- **Branche** : feat/wld-03-<slug>

## Objectif
Rendre le temps atmosphérique et réglable.

## Critères d'acceptation

- [ ] Transition lumineuse continue, pas de flash.
- [ ] Pause fige cycle ; reset prédictible.
- [ ] Nuit maintient visibilité objectifs.

## Tests à fournir
Simuler journée complète, pause et reprise ; revue visuelle.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
