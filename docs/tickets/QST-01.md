# QST-01 — Moteur de quêtes
- **Agent** : Narrative
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : CORE-01
- **Périmètre** : scripts/core/chapter_state.gd; resources/quests/
- **Branche** : feat/qst-01-<slug>

## Objectif
Transformer étapes en quêtes configurables.

## Critères d'acceptation

- [ ] Étapes ordonnées, conditions et transitions explicites.
- [ ] État terminal idempotent et valeurs invalides rejetées.
- [ ] Données de quêtes sans dépendance de rendu.

## Tests à fournir
Tests positifs/négatifs pour chaque transition, reprise.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
