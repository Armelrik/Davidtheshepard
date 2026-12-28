# PLY-03 — Adaptateur de modèles riggés

## État
Livré pour revue humaine : David conserve son maillage et ses animations originales par défaut. Aucune ressource externe ni aucun personnage fourni par un tiers n'est ajouté dans ce ticket. La préparation des modèles futurs ne change ni les collisions (capsule existante), ni les commandes, ni l'appel des brebis, ni les quêtes.

## Réception d'un modèle à intégrer

1. Vérifier la provenance et la licence commerciale **et** les droits de redistribution dans le dépôt public. L'enregistrer dans `assets/README.md` et attendre la validation finale d'Armel. Ne pas ajouter un modèle simplement parce qu'il est téléchargeable gratuitement.
2. Préférer un GLB/glTF 2.0 : maillage avec armature, animations **sur place** (pas de déplacement de la racine à travers le monde), pivot aux pieds, axe vertical +Y. Le format importé doit être un `PackedScene` Godot ; une scène décorative avec un seul `AnimationPlayer` et au moins un `MeshInstance3D`. Si le modèle arrive dans Blender, exporter le maillage, l'armature et les clips retenus vers GLB.
3. Vérifier les animations et leurs noms dans Godot. Repos et marche sont obligatoires, en boucle de préférence ; course et geste d'appel sont facultatifs. Des noms comme `Base/Idle` avec bibliothèque sont acceptés si ce sont les noms exacts. La scène ne doit contenir ni caméra, lumière, collision, script, navigation, lecteur audio autonome, ni AnimationTree. Aucun retargeting automatique n'est réalisé par cet adaptateur.
4. Ouvrir `scenes/player/david_visual.tscn`, sélectionner le nœud enfant `RiggedModel`. Affecter **Model Scene**, l'échelle uniforme, l'offset pour poser les pieds au sol, l'angle Y pour orienter le modèle vers -Z. Renseigner les noms **Idle Animation**, **Walk Animation**, **Run Animation** et **Call Animation**. Laisser les clips facultatifs vides si absents. Si plusieurs `AnimationPlayer` existent, indiquer un chemin relatif à la racine du modèle. Toute propriété reste modifiable dans l'Inspecteur.
5. Le modèle d'origine reste visible si la scène est vide ou invalide. Pour l'intégration depuis du code, affecter les paramètres à l'adaptateur existant puis appeler `rebuild() -> bool`; `validation_message` décrit le résultat, `is_active()` indique si le modèle est utilisé. Le visuel parent se resynchronise à la prochaine mise à jour des poses.

## Contrat runtime
`scripts/player/rigged_visual_driver.gd` ne gère que le visuel du modèle importé, instancié sous un pivot dédié. Il sélectionne les clips à partir de la vitesse **réelle** du CharacterBody3D, avec transition et seuil de course (hystérésis), anime manuellement le lecteur à chaque mise à jour physique et reprend la locomotion après le clip d'appel (durée bornée). Sans course, la marche suffit ; sans appel, le cercle doré original reste lisible. Le geste est actuellement plein corps, donc sans couche simultanée d'animation des jambes ; la marche du CharacterBody3D reste non bloquée. Les animations locomotrices non bouclées peuvent redémarrer mais sont moins fluides. Aucune modification du déplacement racine n'est appliquée à David.

Les lecteurs d'animation supplémentaires sont inactifs sauf celui explicitement choisi. Les pistes audio, de méthodes, d'animations imbriquées et les chemins absolus/sortant du modèle sont rejetés dans les clips sélectionnés. Les fichiers d'entrée doivent néanmoins venir de sources de confiance et rester relus avant intégration.

## Validation réelle

Godot 4.8.stable.official.6b1d9928d, en mode headless à 60 images simulées/seconde.

- `tests/rig_adapter.gd` : 31/31 assertions réussies. Scène de test générée localement avec un vrai AnimationPlayer, une AnimationLibrary et des pistes de propriété : chargement, mouvement de maillage effectif, échelle, pieds, orientation, repos/marche/course, retour du geste d'appel, fallback clips facultatifs, modèle/maillage invalide, collision rejetée, ambiguïté des lecteurs et restauration du visuel original.
- `tests/gameplay_player.gd` : 19/19 assertions réussies, déplacement, collision, cue, appel, orientation et animation procédurale inchangés.
- Suite complète `tests/run.sh` sur copie isolée de la préversion artistique ART-01 et de cet adaptateur (sans les deux autres modules du sprint) : import, boot, chapitre complet, 362/362 assertions réussies ; aucune erreur GDScript ni échec signalé.

Le modèle de test n'est pas un personnage squelettique fourni par l'utilisateur : l'intégration d'un véritable skin/rig, la qualité des transitions, la cadence des pas, la posture, les matériaux et la fluidité sur téléphone restent à contrôler. Aucune amélioration graphique active en l'absence de nouveau GLB. Les tests headless ne constituent pas une mesure de FPS réelle.

Après réception du modèle : tester F5, parcourir le chapitre avec clavier et tactile, vérifier pieds au sol, absence de glissement/maillages déformés, orientation, ombres, arrêt devant un obstacle, appel en marchant, pause/reprise et FPS sur appareil réel. Puis export Windows/Web en Preview ; jamais de fusion ou publication automatique.
