# Sprint 8 — Casting et interactions
Préversion du jeu David le Berger, Melrik Studio. Base Sprint 7 : trois chapitres, progression et quêtes existantes.
## Nouveautés
- David : morphologie plus jeune, rig 65 os, bâton de berger original attaché à la main. Clips idle, marche, course, appel et ramassage. Déplacement et collision inchangés.
- Isaï, Samuel, frère, villageois et villageoise : modèles différenciés par la coiffure et les couleurs ; marche et attente synchronisées aux routines, seul le personnage qui parle bouge pendant un dialogue.
- Panier du chapitre 3 : clip PickUp_Table déclenché par le véritable routeur d'interaction, sans changer l'ordre des missions.
- Les modèles optionnels de NPC indisponibles reviennent aux visuels procéduraux.
## Licence et limites
Les trois sources Quaternius sont CC0. Frostscape (Fab) est exclu. Les modèles ont encore une esthétique fantasy médiévale ; les visages et les costumes ne constituent pas une reconstitution de l'Israël ancien. David est visuellement plus jeune mais reste à affiner. Il n'y a pas de voix ni de synchronisation des lèvres.
Textures 1024 px max David et 512 px max les NPC. Le rendu et les mouvements sont testés par le moteur, mais les performances sur un véritable iPhone restent à mesurer.
## Démarrer
Ouvrir project.godot dans Godot 4.8 standard, renderer Compatibility. F6 pour une scène, F5 pour le menu principal. ZQSD/WASD/flèches, E/espace pour interagir, P/Échap pour pause. Les chapitres suivants se débloquent après les objectifs précédents.
Tests : bash tests/run.sh. Tests cast ciblés : tests/character_cast.gd, tests/quaternius_player.gd, tests/rig_adapter.gd.
La préversion reste soumise à la validation humaine finale. Aucun merge ni déploiement Pages automatique.
