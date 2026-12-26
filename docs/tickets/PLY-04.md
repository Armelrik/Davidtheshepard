# PLY-04 — Interactions unifiées
- **Agent** : Gameplay
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : PLY-01, CORE-03
- **Périmètre** : scripts/player/interaction.gd; contrat flock_called
- **Branche** : feat/ply-04-<slug>

## Objectif
Introduire une interaction réutilisable sans couplage.

## Critères d'acceptation

- [ ] E/ESPACE recrute uniquement les animaux à portée.
- [ ] Interactions NPC/objets via signal ou interface compatible.
- [ ] Retour visuel indique l'action et interdit doublons.

## Tests à fournir
Appeler à 11 et 13 m ; test NPC simulé ; double appui.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
