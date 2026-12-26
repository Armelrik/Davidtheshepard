# WLD-01 — phase 1 : environnement éditable

## Livraison

- Carte Godot statique et originale : `scenes/world/world_map.tscn`, déjà instanciée dans `chapter_one.tscn` (visible en mode édition sans exécuter le jeu).
- Quatre landmarks réutilisables dans `scenes/world/landmarks/` : enclos ouvert et abri, pâturage arboré, bassin bleu de faible profondeur visuelle, rochers de la brebis perdue.
- Quatre props indépendants dans `scenes/world/props/` : olivier stylisé, touffe, rochers, abri de berger. Toutes les primitives et tous les matériaux sont originaux ; aucun modèle, texture ou son externe.
- Éclairage chaud, sol olivâtre nuancé, chemins ocre, végétation, reliefs périphériques stylisés. Cette direction ne prétend pas à une reconstruction historique de la Judée.

## Contrats conservés

Les centres du jeu sont inchangés : enclos (0, 0, 25), pâturage (0, 0, -25), eau (-27, 0, -4), brebis perdue (27, 0, -6). Sol plat 84 m × 84 m (Y = 0), collision de sol et des quatre limites, abri solide 4 × 2 × 4 m centré sur (-10, 1, 29), layer monde 1. Les autres décors sont volontairement non solides ; les clôtures sont des repères graphiques, pas une barrière pour les brebis. Les zones de quête et les scripts de progression ne changent pas.

## Vérification

Godot 4.8.stable.official.6b1d9928d, en headless :

- `bash tests/run.sh` (import, boot, smoke et playthrough complet) : réussi. Smoke 23 contrôles, 0 échec ; playthrough bout en bout, 0 échec.
- `godot --headless --path . --script res://tests/world_scene.gd` : réussi, 43 contrôles, 0 échec.

## Vérification humaine

1. Ouvrir `scenes/world/chapter_one.tscn`. Le nœud WorldMap est un PackedScene. Ouvrir `world_map.tscn` puis éditer les scènes de landmarks ou de props dans leur propre fichier.
2. F5 : observer lisibilité des quatre silhouettes, cohérence des matériaux et éclairage, puis parcourir tout le chapitre. Confirmer l'ouverture des chemins et l'absence de gêne liée aux décors visuels.
3. Vérifier l'esthétique et la visibilité sur le vrai matériel du joueur. Aucun rendu visuel ou benchmark GPU n'a été validé dans cet environnement headless.

## Limites / suite

WLD-01 n'est pas clos : la validation humaine et le navmesh restent à réaliser. Une prochaine étape WLD-01/AI (coordonnée) pourra fournir une NavigationRegion3D avec navigation baked sur le sol et exclusions autour de l'abri, et choisir précisément quels décors deviendront solides. Le test structurel et les raycasts ne remplacent ni un navmesh ni une validation manuelle.
