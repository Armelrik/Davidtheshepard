# ART-01 — Personnages et paysage : première passe artistique

**Branche :** feat/art-01-visual-upgrade, basée sur la préversion intégrée Sprint 3.
**Statut :** à valider par Armel, pas de fusion automatique.

## Objectif
Remplacer les placeholders par des formes originales expressives, conserver une 3D
stylisée mobile et évoquer les collines de Judée sans prétendre à une reconstitution historique.

## Critères d'acceptation
- David : véritable maillage low-poly éditable, vêtements de berger, expression et
  coiffure reconnaissables, bâton ; marche, respiration et appel préservés.
- Brebis : silhouette laineuse, trois variantes, articulation de la marche et
  pâturage ; aucun changement de recrutement, ID, formation ou collision.
- Paysage : terrain et sentiers continus, reliefs à l'horizon, une végétation
  déterministe, repères lisibles ; quatre objectifs et collisions inchangés.
- Mobile : moteur Compatibility, partage des maillages, instanciation végétale,
  budgets géométriques contrôlés, aucune nouvelle dépendance.
- Tests Godot : import, démarrage, suite existante et tests d'art ; export Web
  sans threads ; captures du rendu réel si un renderer est disponible.
- Validation humaine : style, lisibilité sur iPhone/Android, fluidité et fidélité
  de la représentation ; aucune prétention de modèle historique précis.

## À tester à la main
Explorer les quatre repères de jour et de nuit, zoomer et tourner autour de David,
observer les brebis en marche, vérifier que les herbes ne masquent pas les boutons
et que les zones restent navigables. Mesurer FPS et mémoire sur appareils cibles.
