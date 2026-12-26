# PLY-03 — Animations de David
- **Agent** : Gameplay
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : PLY-01
- **Périmètre** : scenes/player/; assets/animations/ (coordination)
- **Branche** : feat/ply-03-<slug>

## Objectif
Remplacer animation primitive par idle/marche et appel cohérents.

## Critères d'acceptation

- [ ] Idle/marche alternent selon vitesse réelle.
- [ ] Transition appel lisible ; animation non bloquante.
- [ ] Modèles/animations originaux ou licences enregistrées.

## Tests à fournir
Observer transitions et changement direction ; test 30 FPS.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
