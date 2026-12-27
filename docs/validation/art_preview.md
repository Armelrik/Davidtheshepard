# ART-01 — Validation locale

Godot 4.8.stable.official.6b1d9928d, moteur Compatibility. Import, démarrage
headless, chapitre complet (5 objectifs), et suite tests/run.sh exécutés :
327 vérifications, zéro échec. Contrôles de budget et maillages : 41 nouvelles
vérifications, incluses dans ce total. Triangles conservateurs (y compris les
maillages cachés et marqueurs) : David 5 866, troupeau 21 960, monde 85 703.
Ce sont des comptes de géométrie, pas des mesures de FPS.

Le modèle OBJ de David a aussi été rendu et inspecté dans Blender (face/dos).
La capture Godot graphique locale n'a pas été possible : aucun serveur X
utilisable. Workflow art-preview pour tenter les captures Godot en CI et
compiler l'export Web. Le point d'eau conserve son dessin antérieur.
À vérifier par Armel : style, rendu Godot, contraste jour/nuit, fluidité et
commandes réelles Safari/Android. Aucun merge, aucune publication Pages automatique.

## Correction après première capture CI
Les quatre PNG ont été produits par Godot 4.8 avec llvmpipe. Inspection des
images : surexposition et panneau d'aide desktop trop haut. Correction de la
balance soleil/ambiance, du calcul différé de hauteur et de la couche Pause
masquée pour les plans rapprochés. Le runner ne dispose pas de carte audio :
utiliser explicitement le pilote Dummy pour la capture, sans impact sur le jeu.
Le nouveau test de régression HUD (4 contrôles) est inclus dans la suite.
