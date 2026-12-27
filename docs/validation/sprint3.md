# Sprint 3 — plan de validation intégrée
La branche preview/sprint-3 combine des PR non fusionnées : caméra #4, tactile #5, interactions #6, cycle jour/nuit #7 et moteur de quêtes #8. Les derniers tickets de sauvegarde et pause sont intégrés seulement après succès des tests.

## Contrôles sur machine réelle
- Démarrer Windows, observer le HUD et les collisions ; mouvement clavier, appel à neuf puis caméra et zoom.
- Sur iPhone/Safari en paysage : joystick + appel simultané, tourner/zoomer, orientation et lisibilité ; repérer les dix brebis.
- Parcourir les cinq objectifs sans téléportation ni échec punitif ; lire les textes sur la fidélité sans attribuer les détails fictifs à l'Écriture.
- Jouer jusqu'au crépuscule puis minuit : vérifier visibilité, ordre des objectifs et framerate. Tester pause/reprise et redémarrage.
- Les tests headless ne constituent ni un test de rendu WebGL, ni une validation Apple App Store, ni une review narrative.

## Résultats
Les PR #9 (UI) et #10 (checkpoint) ont été intégrées à la branche de prévisualisation uniquement, avec résolution du conflit entre caméra et sauvegarde. Godot 4.8 headless : 286 assertions réussies, 0 échec, et parcours intégral terminé ; dont 7 contrôles croisés (pause/cycle/état/sauvegarde). Les tests ne valident pas la fluidité, le rendu ou la persistance Safari sur un téléphone physique.
