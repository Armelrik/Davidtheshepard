# David le Berger — Sprint 7 : les chapitres
Prototype Godot 4.8, rendu Compatibility, français.
- Chapitre 1 : troupeau, pâturage, source, brebis égarée, enclos.
- Chapitre 2 : rencontre avec Isaï, un frère puis Samuel (1 Samuel 16:11–13).
- Chapitre 3 : mission d’Isaï, ramassage d’un panier, livraison (1 Samuel 17:17–18).
Le menu principal débloque la suite après les objectifs. Pause → Menu principal permet de changer de chapitre. Nouvelle partie exige confirmation.
ZQSD/WASD/flèches pour marcher, E ou espace pour interagir, P/Échap pour pause. Contrôles tactiles existants : le bouton devient Parler ou Prendre selon le contexte.
Les conversations sont des adaptations imaginées ; elles ne sont pas des citations bibliques. Le chapitre 3 est une courte préfiguration, pas une restitution exhaustive (la transition du service de David auprès de Saül est omise). Aucun score spirituel.
Les cartes réutilisent le village existant ; pas de nouveaux modèles externes. Le chapitre 1 utilise save_v1.json ; l’accès au chapitre 3 est mémorisé séparément dans levels_v1.json. Les missions 2 et 3 recommencent si quittées avant la fin ; les chapitres débloqués restent accessibles tant que le chapitre 1 est achevé.
Tests automatisés : tests/story_levels.gd et suite tests/run.sh. Validation manuelle finale : parcours sans téléportation, lisibilité, ergonomie tactile, cohérence des dialogues. Export Web et Windows = artefacts CI, pas de publication Pages automatique ni de binaire iOS signé.
