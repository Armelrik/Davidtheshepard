# PLY-02 — Caméra à la troisième personne
- **Agent** : Gameplay
- **État initial** : Partiel (non validé humainement)
- **Dépendances** : PLY-01
- **Périmètre** : scripts/player/camera_controller.gd; intégrateur
- **Branche** : feat/ply-02-<slug>

## Objectif
Améliorer caméra, lisibilité et confort.

## Critères d'acceptation

- [ ] Suivi lissé sans oscillation lors d'un arrêt.
- [ ] La cible et les obstacles restent lisibles ; option sensibilité si orbite.
- [ ] Caméra ne traverse pas un obstacle solide.

## Tests à fournir
Test près abri et frontières ; jouer clavier 5 minutes.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
