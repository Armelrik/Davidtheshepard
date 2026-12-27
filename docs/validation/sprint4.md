# Sprint 4 — intégration
Godot 4.8.stable.official.6b1d9928d, Compatibility, test sur Linux sans fenêtre.
Import, démarrage 120 frames, parcours complet : réussis. Suite tests/run.sh :
446 assertions, zéro échec. 115 nouvelles vérifications :
- WLD-02 village / source : 37.
- QST-02 dialogue et intégration : 35 + 12.
- PLY-03 adapter : 31.
Les 331 vérifications de la préversion artistique restent réussies.
Géométrie conservatrice : monde 103 618 triangles, David 5 866, troupeau 21 960.
Ni ces comptes ni les étapes simulées à 60 images/s ne mesurent les performances
réelles. Les nouveaux PNJ restent temporaires ; aucune scène GLB utilisateur
fournie. Les extérieurs du village seuls sont visitables. Le troupeau conserve
la navigation actuelle, sans navmesh autour de chaque bâtiment.
Captures graphiques et builds demandés à la CI de preview/sprint-4 ; voir
le statut des jobs pour les résultats réels. Validation finale humaine requise.
