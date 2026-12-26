# PLY-01 — Déplacements de David
- **Agent** : Gameplay
- **État initial** : Prototype livré (non validé humainement)
- **Dépendances** : CORE-01, CORE-03
- **Périmètre** : scenes/player/; scripts/player/
- **Branche** : feat/ply-01-<slug>

## Objectif
Rendre la marche prévisible et solide.

## Critères d'acceptation

- [ ] Vitesse constante et diagonale normalisée.
- [ ] Le sol bloque la chute ; limites empêchent la sortie.
- [ ] Direction visuelle suit le mouvement.

## Tests à fournir
Déplacer dans quatre directions, diagonale, collision limite.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
