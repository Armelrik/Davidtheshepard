# AI-06 — Attitudes de soin des brebis

## Comportement

Le rig low-poly existant reçoit des poses de soin purement visuelles, sans
nouveau maillage, matériau, collider ni dépendance. Chaque instance conserve ses
phases d'animation déterministes. Dans le chapitre, après la construction
du rig, l'intégrateur appelle :

```gdscript
animal.visual.configure_care_zones(PASTURE, WATER, PEN)
```

Les arguments sont les centres des vrais repères en coordonnées globales.
Le rig utilise sa propre position et la vitesse planaire réelle déjà passée
par `sheep.gd` dans `update_pose(delta, speed, recruited)`. Aucun autre
paramètre, changement moteur ou contrat de sauvegarde. Sans cette
configuration, le comportement visuel historique du rig autonome est conservé.

| Pose | Condition (rayons horizontaux) | Effet visuel |
|---|---|---|
| marche | vitesse > 0,15 m/s, prioritaire partout | jambes alternées, corps mobile, tête relevée |
| pâturage | à l'arrêt, à 8 m du centre du pâturage | tête relevée/baissée cycliquement |
| boire | à l'arrêt, à 6 m du centre de la source | orientation progressive vers l'eau, petit mouvement de tête |
| repos | à l'arrêt, à 6,5 m de l'enclos | corps abaissé, pattes repliées et respiration douce |
| calme | à l'arrêt hors zones | tête relevée, mouvement léger |

Les rayons sont volontairement plus petits que le rayon de restauration des
besoins (12 m), pour rester proches des surfaces visibles. En cas de chevauchement,
l'ordre est boire, pâturage, repos. `care_pose() -> StringName` expose
`walk`, `graze`, `drink`, `rest` ou `idle` pour tests et capture d'écran.

Dès que la brebis se déplace, les jambes se déplient : aucun sommeil ou
pâturage ne bloque le berger. Le seul mouvement imposé est celui des maillages
du rig ; le corps physique, sa vitesse, le suivi, la collision, le modèle des
besoins et les objectifs n'en dépendent jamais. Les poses cessent lorsque
l'arbre du chapitre est mis en pause par ses mécanismes habituels.

## Vérifications automatiques

Sur Godot 4.8.stable.official.6b1d9928d (mode headless) :

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/sheep_care_pose.gd
# SHEEP CARE POSE RESULT: 24 checks, 0 failures
godot --headless --path . --fixed-fps 60 --script res://tests/sheep_visual.gd
# MESH RESULT: 16 checks, 0 failures
```

Les tests ciblés instancient la scène réelle d'une brebis, utilisent les centres
du chapitre, puis vérifient les poses en fonction de la position + vitesse,
l'orientation vers l'eau, la garde au sol de la tête et des sabots repliés,
les transitions, l'annulation immédiate du repos en mouvement, l'intégrité de
la collision et le maintien de la géométrie partagée.
Le test historique vérifie également la topologie des meshes, les animations
de marche et de pâturage autonomes et le marqueur de brebis perdue.

Une copie isolée du Sprint 5 avec ce module et le branchement des repères
a également réussi l’import éditeur, le démarrage headless de 120 frames,
les deux tests précédents et `tests/art_visuals.gd` (25/25 contrôles).
Le budget reste exactement 2 196 triangles et 7 éléments par brebis, soit
21 960 triangles pour le troupeau. Aucun nouvel objet de collision.
La suite globale du Sprint 6 appartient à l’intégrateur.

## Limites / revue humaine

- Animation du rig procédural actuel, pas de squelette riggé fourni par Armel.
- Il ne s'agit pas de locomotion autonome vers les zones ni d'un nouveau
  comportement de l'IA : les brebis qui suivent le joueur restent sous le
  contrôle du système de suivi, et une brebis en déplacement ne simule pas de
  boire. Le repos visuel n'est pas une condition d'avancement de la quête.
- Les limites de garde au sol sont vérifiées dans le repère du rig et sur
  terrain plat. Pas d'adaptation à une pente, à une profondeur d'eau 3D ou à
  un futur rig importé.
- Le test headless contrôle les transformations, pas l'aspect visuel ou les
  FPS. Aucun test sur un appareil iPhone physique. Aucune capture réelle locale
  (pas de serveur graphique présent).
- À tester avec le jeu : laisser la formation se stabiliser au pâturage, à la
  source et au retour à l'enclos ; marcher ensuite pour reprendre le troupeau.
  Vérifier la lisibilité des poses, l'absence de glissement gênant et la
  fluidité dans le rendu Web et Windows. Revue humaine finale par Armel.
