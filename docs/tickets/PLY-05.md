# PLY-05 — Inventaire et objets
- **Agent** : Gameplay
- **État initial** : À faire (non validé humainement)
- **Dépendances** : PLY-04
- **Périmètre** : scripts/player/inventory.gd; resources/items/
- **Branche** : feat/ply-05-<slug>

## Objectif
Gérer objets utiles limités, sans monnaie réelle.

## Critères d'acceptation

- [ ] ID unique et quantité non négative.
- [ ] Collecte/consommation idempotentes ; plein géré.
- [ ] Affichage simple et données sérialisables.

## Tests à fournir
Test ajout, retrait, vide, doublon et restauration.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
