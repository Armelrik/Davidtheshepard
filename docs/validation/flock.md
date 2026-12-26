# AI-02 — Cohésion et séparation, phase 1

## Livraison

- `flock_controller.gd` calculs déterministes, anneau de dix places fixes (rayon 3,2 m), correction de position et anticipation de la vitesse réelle de David, distance de répulsion des brebis 1,75 m et dégagement du berger 1,65 m.
- `sheep.gd` accélération/freinage continus, suivi plafonné à 7,3 m/s, rattrapage à 9 m/s au-delà d'une erreur de placement de 5,5 m. Orienter la silhouette selon le déplacement réel. Préserver le pâturage autour du point initial de chaque brebis.
- La séparation agit sur les brebis locales (même parent, groupe `shepherd_flock`), sans activer de collision entre elles et sans téléportation. Les IDs, `following`, `recruit(player)`, le groupe de dix et les états de quête restent inchangés.

## Vérification headless (Godot 4.8.stable.official.6b1d9928d)

- `bash tests/run.sh` : import et démarrage, 23 contrôles smoke, parcours intégral des cinq étapes sans téléportation.
- `godot --headless --path . --fixed-fps 60 --script res://tests/flock_steering.gd` : 12 contrôles, aucun échec. Espacement minimal des centres mesuré sur rassemblement, déplacements et virages : 1,767 m (seuil de test 1,30 m). Erreur maximale initiale 0,080 m, puis 0,079 m après arrêt/virages. Retard artificiel de 11,995 m réduit à 10,420 m pendant que le joueur continue à marcher, puis récupération complète des places à moins de 0,5 m à l'arrêt. Vitesse de commande observée au plus 9 m/s. Dix IDs stables et le recrutement local des neuf brebis initiales sont contrôlés, récupération de la dixième et retour avec les dix vérifiés par le parcours existant. Les mesures sont celles du scénario automatisé sur la carte initiale ; elles ne sont pas une garantie de distance minimale universelle.

Le retard est simulé en suspendant temporairement le tick physique d'une seule brebis, sans modifier la position. La séparation est souple, et un départ sur la même position a une réponse répulsive déterministe opposée. Le test dédié n'est pas ajouté à `tests/run.sh` dans cette branche : le script partagé relève de QA, commande ci-dessus pour une vérification manuelle ou CI.

## Limites / recette humaine

L'IA ne construit pas encore de chemin autour des obstacles : `NavigationAgent3D` et le navmesh relèvent du ticket AI-01. Une brebis peut encore se coincer contre un mur ou chevaucher momentanément une autre brebis dans un passage étroit. Les collisions entre brebis restent volontairement désactivées ; la séparation est un steering local (O(n²) pour dix animaux), pas une contrainte physique stricte. La carte et l'API du chapitre restent inchangées.

Lancer F5, appeler les neuf brebis, observer le rassemblement en anneau ; avancer puis effectuer des virages brusques et s'arrêter. Vérifier la lisibilité des silhouettes, le suivi et le confort. Accomplir de nouveau les cinq étapes, et vérifier la dixième brebis et le compteur final. Aucune capture ni validation visuelle n'a été effectuée dans cet environnement headless. Pas de validation humaine ou fusion implicite.
