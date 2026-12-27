# Backlog 30 tickets — roadmap provisoire

Les états « prototype livré » et « partiel » indiquent le code initial, pas une validation finale. Priorité P0 : rendre le premier chapitre robuste. Les semaines sont indicatives ; les dépendances priment.

| ID | Tâche | Agent | Dépendances | État |
|---|---|---|---|---|
| [CORE-01](tickets/CORE-01.md) | Fondations Godot 3D | Core | — | Prototype livré |
| [CORE-02](tickets/CORE-02.md) | Dépôt et règles de contribution | Core | CORE-01 | Prototype livré |
| [CORE-03](tickets/CORE-03.md) | Contrôles PC et mobile | Core | CORE-01 | Partiel |
| [CORE-04](tickets/CORE-04.md) | Sauvegarde locale versionnée | Core | CORE-01, QST-01 | À faire |
| [CORE-05](tickets/CORE-05.md) | Validation automatisée | QA | CORE-01, CORE-02 | Prototype livré |
| [PLY-01](tickets/PLY-01.md) | Déplacements de David | Gameplay | CORE-01, CORE-03 | Prototype livré |
| [PLY-02](tickets/PLY-02.md) | Caméra à la troisième personne | Gameplay | PLY-01 | Partiel |
| [PLY-03](tickets/PLY-03.md) | Animations de David | Gameplay | PLY-01 | Partiel |
| [PLY-04](tickets/PLY-04.md) | Interactions unifiées | Gameplay | PLY-01, CORE-03 | Partiel |
| [PLY-05](tickets/PLY-05.md) | Inventaire et objets | Gameplay | PLY-04 | À faire |
| [AI-01](tickets/AI-01.md) | Déplacement autonome des brebis | IA | CORE-01 | Préversion S5 · revue humaine |
| [AI-02](tickets/AI-02.md) | Comportement du troupeau | IA | AI-01 | Partiel |
| [AI-03](tickets/AI-03.md) | Suivre le berger | IA | AI-02, PLY-04 | Prototype livré |
| [AI-04](tickets/AI-04.md) | Faim, soif et repos | IA | AI-03, WLD-02 | Préversion S5 · revue humaine |
| [AI-05](tickets/AI-05.md) | Brebis égarées et prédateurs | IA | AI-03, WLD-05 | Partiel |
| [WLD-01](tickets/WLD-01.md) | Pâturages et carte 3D | World | CORE-01 | Prototype livré |
| [WLD-02](tickets/WLD-02.md) | Bethléem et point d'eau | World | WLD-01 | Partiel |
| [WLD-03](tickets/WLD-03.md) | Cycle jour/nuit | World | WLD-01 | À faire |
| [WLD-04](tickets/WLD-04.md) | Végétation et ressources | World | WLD-01 | Partiel |
| [WLD-05](tickets/WLD-05.md) | Zones d'exploration | World | WLD-01, QST-01 | Partiel |
| [QST-01](tickets/QST-01.md) | Moteur de quêtes | Narrative | CORE-01 | Partiel |
| [QST-02](tickets/QST-02.md) | Système de dialogues | Narrative | QST-01, PLY-04 | À faire |
| [QST-03](tickets/QST-03.md) | Progression spirituelle | Narrative | QST-02 | Préversion S5 · revue humaine |
| [QST-04](tickets/QST-04.md) | Événements bibliques | Narrative | QST-02, QST-03 | À faire |
| [QST-05](tickets/QST-05.md) | Premier chapitre jouable | Narrative | QST-01, AI-03, WLD-01, UI-01 | Prototype livré |
| [UI-01](tickets/UI-01.md) | HUD, menus et accessibilité | UI | CORE-03, QST-01 | Partiel |
| [AUD-01](tickets/AUD-01.md) | Ambiance sonore originale | Audio | WLD-01, PLY-01 | À faire |
| [QA-01](tickets/QA-01.md) | Tests d'intégration et playtest | QA | CORE-05, QST-05 | Partiel |
| [QA-02](tickets/QA-02.md) | Optimisation mobile | QA | CORE-03, UI-01, AI-03, WLD-04 | À faire |
| [REL-01](tickets/REL-01.md) | Export du premier prototype | QA | QA-01 | À faire |


## Vagues de travail recommandées
1. Fondations : vérifier CORE-01/02/05 et ouvrir CORE-03 ; Core, QA, Gameplay.
2. En parallèle après contrats : PLY-02/03/04, AI-01/02/03, WLD-01/02. Répartir sans toucher au fichier d'intégration.
3. Quêtes/UI : QST-01, UI-01, puis QST-02/03 ; intégrer AI-03 + WLD-01, playtest QST-05.
4. Save, polish, audio : CORE-04, WLD-03/04/05, AI-04/05, PLY-05, AUD-01. Dépendances selon tableau.
5. Validation et version PC : QA-01 → REL-01 ; QA-02 seulement quand les contrôles tactiles sont prêts. QST-04 prépare les chapitres suivants après revue.

## Revue Sprint 4
WLD-02 : hameau et source enrichis, implémentés pour revue.
QST-02 : dialogues d'Isaï et de l'artisan, boutons tactiles et clavier,
implémentés pour revue. PLY-03 : adaptateur de maillages animés, prêt pour
les modèles à recevoir ; retargeting/validation des actifs réels non réalisés.
La préversion combinée est distincte de main ; tous les états restent soumis
à l'approbation humaine.

## Extension Sprint 6 (nouveaux tickets, distincts des 30 initiaux)
| ID | Travail | Périmètre | État |
|---|---|---|---|
| [WLD-06](tickets/WLD-06.md) | Routines courtes et animation des villageois, interaction proche préservée | World/Narrative | Préversion S6 · revue humaine |
| [AI-06](tickets/AI-06.md) | Poses de pâturage, boisson et repos, sans modifier la locomotion | IA/Art | Préversion S6 · revue humaine |
| [QST-06](tickets/QST-06.md) | Service facultatif de village (panier), sans progression forcée | Narrative | Préversion S6 · revue humaine |
