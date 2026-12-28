# David le Berger — Sprint 4 : le village prend vie
Préversion de travail à valider par Armel, Melrik Studio.

## Jouer
Windows : décompresser puis lancer David_le_Berger.exe, sans installation de
Godot. Web : servir le contenu de l'archive avec un serveur HTTP(S) ; ouvrir
index.html depuis Safari/Chrome. Pas de compte Apple Developer nécessaire pour
la version Web. Aucun accès réseau ou compte utilisateur dans le jeu.

ZQSD/flèches ou joystick pour marcher ; E/espace ou bouton tactile appelle les
brebis, et permet aussi de parler quand David est à proximité d'un personnage.
La caméra peut tourner et zoomer, Pause permet de reprendre ou recommencer
après confirmation. Les cinq objectifs historiques restent prioritaires.
Le hameau au sud-est est une zone d'exploration libre, les conversations sont
facultatives et ne modifient pas la progression ni le fichier de sauvegarde.

## Direction créative
Hameau de fiction évoquant Bethléem, non reconstitution historique. Les
conversations sont imaginées à titre pédagogique, inspirées de la responsabilité
de David, et ne sont pas des citations bibliques. Références séparées des
dialogues et validation théologique finale par Armel.

## Intégration de modèles
Le modèle actuel reste actif par défaut. Le modèle riggé fourni ultérieurement
doit être intégré selon sa licence et disposer des animations idle / walk, puis
run et call si disponibles. Contrôle du format, échelle, orientation, squelette
et animations avant remplacement ; aucun modèle tiers n'a été ajouté.

## Validation
Branches WLD-02 (hameau), QST-02 (conversations), PLY-03 (adaptateur visuel),
puis branche de prévisualisation intégrée. Pas de fusion dans main, pas de
publication publique automatique. Voir les PR et logs GitHub pour résultats.
