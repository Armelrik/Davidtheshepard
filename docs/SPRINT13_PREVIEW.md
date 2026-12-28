# Sprint 13 — Atmosphère et mise en scène

Godot 4.8 Compatibility. Préversion empilée depuis Sprint 12, soumise à
la validation artistique, sonore et biblique d'Armel.
- Ouverture courte propre à chacun des cinq chapitres : titre et repère
  biblique hors dialogue, fondu doux, aucune nouvelle citation attribuée à Dieu,
  pas de blocage des commandes ; le chapitre 4 garde son statut rétrospectif.
- Ambiance sonore non musicale originale, procédurale : aucun fichier tiers.
  Le son ne démarre qu'après une action utilisateur ; la pause de jeu suspend
  l'environnement. Le bouton Son dans la pause permet de couper/rétablir
  le Master pour la session. Aucun changement de sauvegarde, aucune musique.
- Palette de l'enclos et des repères naturels adoucie. Détails visuels
  indépendants des collisions, objectifs et déplacements.

## Validation manuelle
Ouvrir project.godot puis F5, ou utiliser l'export Windows. L'export Web
doit être servi via HTTPS ; vérifier en particulier le premier geste
d'activation du son dans Safari iOS et les commandes tactiles. Vérifier
mute/reprise et caractère agréable des sons à l'oreille,
les introductions à plusieurs tailles, la lisibilité des repères et la
palette de l'enclos. Aucun test sur un iPhone physique ni mesure de FPS
mobile n'est garanti. Les captures graphiques (27 attendues) sont générées
dans la CI sous OpenGL logiciel. Aucun merge ni publication automatique.
