# WLD-03 — Cycle jour/nuit d'ambiance

## Fonctionnement proposé

- Script `scripts/world/day_cycle.gd` attaché au nœud `WorldMap/Lighting` existant ; aucun changement du chapitre, du joueur, de l'IA et des quêtes.
- Un cycle complet dure **360 secondes** par défaut. Le chapitre commence au matin (phase **0,37**, où 0 = minuit, 0,25 = aube, 0,5 = midi, 0,75 = crépuscule).
- Dans l'inspecteur du nœud Lighting, `day_duration_seconds`, `start_phase` et `auto_advance` permettent de régler l'ambiance ou de la figer. `reset_cycle()` revient au matin choisi ; `set_phase()` fixe immédiatement une phase. La scène de chapitre se recharge au même matin avec R.
- Une courbe sinusoïdale adoucie anime sans rupture les couleurs du ciel, la lumière et sa direction. Une lumière directionnelle unique simule aussi une douce lumière lunaire ; aucune nouvelle ombre dynamique supplémentaire.
- Énergie minimale ambiante 0,55 et directionnelle 0,42 : des valeurs volontairement conservatrices pour garder les brebis et le repère doré lisibles. Un jour peut passer sans aucune pénalité de mission.
- Les ressources mutables du ciel et de l'environnement sont dupliquées pour chaque carte. La carte d'irradiance est de taille 64 et les mises à jour explicites de sa couleur sont limitées dans le temps ; la charge effective est à mesurer sur les appareils cibles.
- Le cycle s'arrête lorsque l'arbre de scènes est en pause ou `auto_advance` désactivé. Il reste purement cosmétique, indépendant de la sauvegarde et du système de quêtes.

## Vérification réellement exécutée

Godot 4.8.stable.official.6b1d9928d, Linux, mode headless.

| Exécution locale | Résultat |
|---|---|
| Import éditeur sans interface + démarrage 120 frames | OK |
| `tests/smoke.gd` | 23 contrôles, 0 échec |
| `tests/playthrough.gd` | Parcours complet, 0 échec |
| `tests/world_scene.gd` | 43 contrôles, 0 échec |
| `tests/gameplay_player.gd` | 19 contrôles, 0 échec |
| `tests/flock_steering.gd` | 12 contrôles, 0 échec |
| `godot --headless --path . --fixed-fps 60 --script res://tests/day_cycle.gd` | 23 contrôles, 0 échec |

Le nouveau test balaie 1 440 échantillons de phase répartis sur deux cycles complets, vérifie les transitions d'énergie et de couleur, la rotation continue de la source, les minima d'éclairage, l'écoulement réel des frames avec pause/reprise, le réglage de la durée, le bouclage, la réinitialisation, l'isolation des ressources et l'indépendance du moteur de quêtes. Aucun échec ni erreur de script pendant les exécutions finales.

## Limites / validation humaine nécessaire

Aucune capture de rendu : l'environnement d'exécution n'a ni serveur d'affichage, ni Xvfb, ni interface GPU DRI disponible. Le test automatisé mesure les paramètres d'éclairage et non la perception visuelle réelle ; ni le contraste à l'écran, ni le framerate mobile n'ont été validés. La palette, la longueur du cycle et l'intensité des ombres sont des propositions à approuver par Armel. La nuit est pensée comme une ambiance lisible, non une simulation astronomique ou une affirmation historique/scripturaire.

Pour la revue graphique dans Godot :
1. Ouvrir `scenes/world/world_map.tscn`, sélectionner Lighting, régler temporairement `day_duration_seconds` à 30, sauvegarder sur une copie de travail et lancer le chapitre.
2. Observer la lisibilité des brebis, du joueur, des quatre repères et du HUD à l'aube, à midi, au crépuscule, à minuit (mode paysage également).
3. Revenir au réglage de production 360 s ; tester pause et reprise via la pause de l'arbre de scènes. R doit ramener au matin.
4. Sur iPhone / Safari lorsque le build Web est disponible : mesurer la fluidité réelle et vérifier que les ombres et la couleur du ciel restent confortables. Aucun critère visuel ne peut être considéré comme validé avant cette revue.

Statut : candidat à revue, non fusionné, validation finale par Armel.
