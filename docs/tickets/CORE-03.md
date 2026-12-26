# CORE-03 — Contrôles PC et mobile
- **Agent** : Core
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : CORE-01
- **Périmètre** : scripts/core/controls.gd; contrat UI
- **Branche** : feat/core-03-<slug>

## Objectif
Compléter les commandes clavier par manette et tactile.

## Critères d'acceptation

- [ ] ZQSD/WASD/flèches sans vitesse diagonale supplémentaire.
- [ ] Joystick et bouton appel utilisent les mêmes actions.
- [ ] Relâcher ou quitter une touche remet sa valeur à zéro.

## Tests à fournir
Tests Input.action_press ; test manette et appareil tactile réel.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
