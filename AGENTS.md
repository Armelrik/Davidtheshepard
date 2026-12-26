# Melrik Studio — règles pour tous les agents

## Mandat
Livrer un jeu original, familial, fidèle à l'intention biblique et agréable avant toute sophistication technique. Armel (directeur créatif) a la validation finale. Ne jamais présenter une extrapolation narrative comme un fait scripturaire.

## Avant de coder
Lire README, docs/GAME_DESIGN.md, docs/ARCHITECTURE.md, docs/BIBLE_REFERENCES.md et le ticket assigné. Examiner les fichiers existants, brancher depuis main à jour. Donner un plan bref, identifier dépendances et fichiers prévus. Si un contrat partagé change, solliciter Core/intégrateur et attendre décision avant modification ; pas de modification silencieuse.

## Périmètres
| Rôle | Propriété principale |
|---|---|
| Core | project.godot, scripts/core/ (sauf chapter_state partagé), sauvegarde, architecture |
| Gameplay | scenes/player/, scripts/player/, interactions |
| IA | scenes/animals/, scripts/animals/ |
| World | scenes/world/, scripts/world/geometry.gd, environnement |
| Narrative | docs/BIBLE_REFERENCES.md, resources/quests/, resources/dialogues/, scripts/core/chapter_state.gd |
| UI | scenes/ui/, scripts/ui/, accessibilité |
| Audio | assets/audio/, scripts/audio/ |
| QA | tests/, workflows/, docs/VALIDATION.md |
`scripts/world/chapter_one.gd` est une frontière d'intégration, propriété de l'intégrateur ; soumettre un patch proposé plutôt que l'éditer simultanément. Toute nouvelle dépendance doit être validée.

## Règles techniques
Godot 4.8 standard, GDScript, rendu Compatibility. Typage des paramètres et retours, signaux plutôt que dépendances circulaires, _physics_process pour CharacterBody3D, ressources et scènes réutilisables. Pas de scènes monolithiques nouvelles ; pas de services cloud ni télémetrie pour le MVP. Ressources res://, sauvegardes user://. Métadonnées .uid à conserver si générées ; .godot et exports à ignorer. Français pour joueur et documentation ; code et noms en anglais. Aucun modèle ou extrait média protégé, aucun asset non licencié. Déclarations de provenance et crédits dans assets/README.md.

## Validation / DoD
- Un ticket, branche dédiée, diff minimal, pas de réécriture non demandée.
- Critères d'acceptation couverts ; nouveaux tests si logique modifiée.
- Import headless, boot, tests et contrôle des erreurs ; attacher logs et version exacte.
- Expliquer ce qui reste non testé, limites, risques et procédure de test manuel.
- PR avec captures si changement visuel, description, fichiers et ticket ; reviewers humains pour narration, style et gameplay.
- Ni merge ni publication automatique. Ne pas marquer « validé » avant accord explicite d'Armel.
- Ne pas exposer secrets, données personnelles ou clés. Si dépôt public, demander accord avant ajout d'actifs ou contenu privé.

## Travail concurrent
Maximum une branche par ticket ; trois modules indépendants en parallèle (selon capacité). Core publie contrats en premier, agents travaillent uniquement sur leurs périmètres, intégrateur arbitre les conflits, QA valide chaque PR. Ne pas écraser le travail d'un autre agent. Éviter les tickets dépendants en même temps.
