# WLD-06 — Routines des villageois
Préversion, non validée humainement.

## Livraison
Le PNJ existant (scripts/narrative/villager.gd) conserve son identité, sa
ressource de dialogue, sa portée d'interaction et son emplacement de départ.
Un déplacement local optionnel lui donne de la vie, sans ajout de ressources
externes ni de quête biblique. Les routines inventées évoquent un hameau
paisible : elles ne prétendent pas reproduire l'itinéraire historique d'Isaï.

### Contrat
Avant add_child, assigner à un PNJ une PackedVector3Array de 2 à 12 décalages
XZ relatifs à sa position initiale (dans les axes du parent). Premier point
Vector3.ZERO, pas de répétition du premier point à la fin ; boucle fermée
automatiquement. Points à 12 m maximum de l'origine, jambes de 0,20 m minimum.
Sur le premier tick physique, vérification de **chaque segment**, y compris
le retour à l'origine, via le cache planaire des boîtes solides (AI-01,
marge de 0,80 m). Sans sol borné, avec points non plans ou non finis,
ou si un segment traverse une boîte, le PNJ ne se déplace pas. La routine
sans configuration reste statique et compatible avec les anciens tests.

Sur le terrain actuel, les deux routes contrôlées sont :
- Isaï : origine (21, 0, 19), décalages (0,0,0), (-2.5,0,-1.5), (-1,0,-3.5).
- Artisan : origine (28, 0, 25), décalages (0,0,0), (3,0,-1), (3,0,-4).

Vitesse 1,25 m/s, attente initiale 2 s (export `routine_initial_wait`),
puis 1,2 s à chaque sommet. Pas de téléportation ni de mouvement dans un
rayon de 4 m de David, ce qui facilite l'accès au dialogue (3 m de portée).
Une pause du SceneTree fige également la routine et les poses. La silhouette
procédurale originale balance bras et pieds à la marche, puis retrouve un
léger mouvement de respiration à l'arrêt. Un futur visual_override garde
son propre modèle animé (aucun remplacement d'animation externe ici).

## Tests réellement exécutés
Godot 4.8.stable.official.6b1d9928d, Linux headless, 60 ticks/s :
```bash
godot --headless --path . --check-only --script res://scripts/narrative/villager.gd
godot --headless --path . --fixed-fps 60 --script res://tests/villager_routine.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dialogue.gd
```
- Parse du script : réussi.
- Routine : **16 vérifications, 0 échec**. Test avec la vraie scène WorldMap :
  routes, bornes du terrain, maison, mouvement, pose, pause du dialogue,
  arrêt à proximité, reprise, boucle de 1200 ticks, temps d'attente et
  séparation des deux PNJ. Aucun franchissement des colliders testés.
- Dialogue existant : **35 vérifications, 0 échec**.

## Limites / à valider
Le PNJ reste Node3D non solide, comme auparavant. Trajet fixe, sol plan, cache
statique, pas de navmesh, pas d'évitement dynamique de la foule, ni contrôle
des objets purement décoratifs sans collider. Les routes ont été sélectionnées
pour éviter les accessoires visibles mais leur rendu doit être confirmé dans
les captures et testé par une personne. La marche n'est pas encore une
animation squelettique ; les modèles riggés seront intégrés après vérification
de licence et d'animations. Pas de sauvegarde de la position des PNJ,
simulation réseau, ni validation sur un iPhone physique.

Validation humaine : approcher Isaï et l'artisan, attendre plusieurs secondes,
les observer marcher puis revenir, dialoguer, ouvrir le carnet et la pause,
vérifier la reprise. Confirmer l'allure, l'immersion et l'absence de passages
visuellement artificiels. Pas de publication ni fusion sans validation humaine.
