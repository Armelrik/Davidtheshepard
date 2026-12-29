# David le Berger — Melrik Studio
**Préversion 0.2.0 · douze chapitres · 3D originale · Godot 4.8 · GDScript**

Un jeu d'aventure biblique familial : apprendre la fidélité à travers le soin d'un troupeau. Le premier chapitre est une fiction pédagogique inspirée de 1 Samuel 16–17 ; il ne prétend pas reconstituer des événements bibliques précis.

## Démarrage en 3 minutes
1. Décompresser l'archive dans un dossier de travail. Ne pas importer le ZIP directement si le projet est déjà extrait.
2. Ouvrir Godot 4.8 (édition standard, pas besoin de .NET). Dans le gestionnaire de projets : **Importer** → choisir `project.godot` → Importer et modifier.
3. Appuyer sur **F5** (ou le bouton ▶). Le menu principal `scenes/ui/main_menu.tscn` permet de reprendre ou de commencer le chapitre 1, puis de débloquer les chapitres suivants.
4. Se déplacer par ZQSD, WASD ou flèches ; E ou Espace appelle les brebis ou interagit selon le contexte ; R ouvre la confirmation de redémarrage.
5. Suivre le chevron flottant ivoire et vert et les indications du HUD : rassembler neuf brebis, pâturage, eau, retrouver la dixième, retour à l'enclos. Le marqueur et la distance indiquent chaque destination. Attendre les brebis si elles sont en retard.

Aucun téléchargement d'asset supplémentaire n'est requis : les modèles Quaternius adaptés (CC0) sont inclus, avec leur provenance, et les paysages low-poly sont générés par code. Le rendu reste une **préversion**. Les versions Windows et Web (commandes tactiles incluses) sont produites par GitHub Actions. Aucun compte ni service réseau n'est nécessaire pour le jeu local.

## Tests locaux
Linux/macOS (adapter le chemin au binaire) : `GODOT=/chemin/vers/godot bash tests/run.sh`.
Windows PowerShell (adapter le chemin) :
```powershell
$godot = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --path . --editor --import --quit
& $godot --headless --path . --quit-after 120
& $godot --headless --path . --script res://tests/smoke.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/playthrough.gd
```
Le script sort avec le code 1 si un contrôle échoue. Vérifier aussi l'absence de SCRIPT ERROR dans les logs. Voir `docs/VALIDATION.md` pour ce qui a réellement été testé.

## Production avec agents
- `AGENTS.md` : règles communes et zones de propriété.
- `docs/GAME_DESIGN.md` : vision, narration, mécaniques, progression.
- `docs/ARCHITECTURE.md` : scènes, API, collisions, conventions.
- `docs/BIBLE_REFERENCES.md` : distinction Texte / extrapolation et garde-fous.
- `docs/AGENT_PROMPTS.md` : huit briefs prêts à lancer.
- `docs/BACKLOG.md` et `docs/tickets/` : trente tickets indépendants, dépendances, critères.
- `.github/workflows/godot-ci.yml` : pipeline d'import et tests.
- `.github/pull_request_template.md` : validation humaine avant fusion.

## GitHub
Dépôt identifié : https://github.com/Armelrik/Davidtheshepard
Si le dépôt est vide, le cloner puis copier **le contenu** de ce dossier dans le clone (hors .godot). Vérifier que le dépôt est privé si le projet n'est pas destiné à une publication ouverte. Puis :
```bash
git add .
git commit -m "chore: initialize David le Berger starter kit"
git push -u origin main
```
Ne pas écraser un dépôt existant ; créer une branche dédiée si du code est présent.
Pour chaque ticket : branche `feat/<id>-<slug>`, tests locaux, PR, revue agent QA, test humain, fusion par Armel. Les huit rôles sont des responsabilités, pas huit tâches obligatoirement concurrentes.

## Propriété et assets
Pas de licence open source supposée ; le propriétaire décidera de la licence et des conditions de diffusion. Aucun actif tiers intégré. Tenir un registre des sources/licences avant toute intégration (`assets/README.md`).

## Préversion artistique ART-01
La branche dédiée poursuit la préversion Sprint 3 : nouveaux maillages de David,
brebis animées et paysage enrichi. Toujours Godot 4.8 Compatibility, sans asset
externe ni plugin. Les fichiers OBJ de David peuvent être ouverts dans Blender ;
le générateur Python est fourni. Le script `tools/capture_art.gd` produit des
captures PNG du chapitre (pas de maquette) dans une session Godot graphique :
`godot --path . --script res://tools/capture_art.gd -- /chemin/absolu/captures`.
La CI Art preview exporte le jeu Web et tente les captures. Ne publie pas
automatiquement sur GitHub Pages ; attendre la validation humaine finale.

## Préversion Sprint 4 — le hameau
Voir [guide de préversion](docs/SPRINT4_PREVIEW.md). La zone de Bethléem
est optionnelle, à l'est de l'enclos. Le bouton d'action bascule sur Parler
près d'un villageois. Les conversations sont facultatives et fictives.
Les tests d'animation et le guide de réception des futurs GLB riggés sont dans
[PLY-03](docs/validation/rig_adapter.md). Le modèle de David actuel reste
affiché tant qu'aucune scène animée compatible n'est assignée.

## Préversion Sprint 5 — prendre soin du troupeau
Voir [guide de préversion](docs/SPRINT5_PREVIEW.md). Les besoins des dix brebis
sont suivis sans sanction ; le carnet (J ou bouton Carnet) s'enrichit avec les
étapes du chapitre. Les obstacles statiques du village disposent d'un
contournement local, sans navmesh. Le carnet et les besoins n'altèrent pas la
sauvegarde. Windows et Web prévus sur la branche preview/sprint-5 ; validation
humaine avant fusion ou publication.

## Préversion Sprint 6 — Bethléem vivant
Voir [guide de préversion](docs/SPRINT6_PREVIEW.md). Routines locales de villageois,
poses visuelles de soin dans les zones, petite mission facultative de service.
La progression principale est inchangée et la lumière est adoucie. Le jeu reste
une fiction pédagogique, pas une reconstitution attestée.

### Sprint 7 — Chapitres et interactions
Le menu principal permet de poursuivre le chapitre 1, déverrouiller la rencontre avec Samuel, puis effectuer une mission de livraison. [Guide Sprint 7](docs/SPRINT7_PREVIEW.md).

### Sprint 8 — Casting riggé
David a un bâton et une morphologie adaptée. Les autres personnages du village sont animés et les interactions sont conservées. Voir [guide Sprint 8](docs/SPRINT8_PREVIEW.md).

### Sprint 9 — Le palais
Nouveau chapitre 3D inspiré de 1 Samuel 16:14–23 (retour en arrière), inventaire de mission et migration des sauvegardes. Voir [la préversion et les limites](docs/SPRINT9_PREVIEW.md). Les exports Windows et Web sont préparés par les workflows de la branche `preview/sprint-9-palace` et restent soumis à la validation humaine.

### Sprint 10 — David et Goliath
Cinquième chapitre inspiré de 1 Samuel 17, exploration, dialogue, collecte de cinq pierres et défi d'adresse symbolique. Voir [préversion](docs/SPRINT10_PREVIEW.md). Workflows Windows/Web et captures sur `preview/sprint-10-elah` ; validation humaine requise.

### Sprint 11 — Direction artistique
Repère d'objectif compact et palette naturelle plus douce dans les cinq chapitres. Voir [préversion](docs/SPRINT11_PREVIEW.md). Workflows Windows/Web et captures sur `preview/sprint-11-art-direction` ; validation humaine requise.

### Sprint 12 — Immersion et préparation des assets
Détails originaux de la vallée et du palais, nouvelle expressivité des brebis,
personnage orienté vers les interactions et dialogues harmonisés. Voir
[préversion Sprint 12](docs/SPRINT12_PREVIEW.md) et
[protocole de réception des modèles](docs/ASSET_INTAKE.md).
La branche `preview/sprint-12-immersion` prépare Windows, Web et captures, sans fusion ni publication automatique.

### Sprint 13 — Atmosphère et mise en scène
Ouvertures de chapitres non bloquantes, premiers bruitages d'environnement
originaux, bouton son dans la pause et palette des pâturages adoucie.
Voir [préversion Sprint 13](docs/SPRINT13_PREVIEW.md). Les exports sur
`preview/sprint-13-atmosphere` ne publient pas Pages et restent à valider.

### Sprint 14 — Vie du village et du troupeau
Une nouvelle mission de service facultative, un hameau enrichi et des
comportements individuels du troupeau. Le parcours biblique principal reste
inchangé. Voir [préversion Sprint 14](docs/SPRINT14_PREVIEW.md). La branche
`preview/sprint-14-village` prépare les exports Windows/Web et les captures,
sans fusion ni publication automatique.

### Sprint 15 — Exploration, repos et sac de service
Un endroit à découvrir, un camp de repos facultatif et la visualisation des
objets de service portés au chapitre 1. Voir [préversion Sprint 15](docs/SPRINT15_PREVIEW.md).
Les exports Windows/Web et captures sont construits sur
`preview/sprint-15-exploration` ; aucune publication Pages automatique.

### Sprint 16 — Direction artistique
Menu avec vignette 3D originale et rendu isolé statique, détails naturels
supplémentaires du paysage et finition des personnages riggés existants.
Voir [préversion Sprint 16](docs/SPRINT16_PREVIEW.md). Exports de validation sur
`preview/sprint-16-art`, sans fusion ni publication automatique.

### Sprint 17 — Immersion et gestes mobiles
Voir [préversion Sprint 17](docs/SPRINT17_PREVIEW.md). La branche empilée
`preview/sprint-17-immersion` prépare Windows, Web et captures sans publication
automatique ; la fusion dépend de la validation humaine des Sprints 16 et 17.

### Sprint 18 — Un cœur selon Dieu
Les cinq introductions et dialogues soulignent les qualités de Dieu
illustrées par David. Le carnet propose six réflexions et applications
facultatives, et le premier chapitre accueille un voyageur à qui partager
du pain sans récompense chiffrée. Voir [préversion Sprint 18](docs/SPRINT18_PREVIEW.md).
Branche empilée `preview/sprint-18-heart`, exports de validation uniquement.


### Sprint 19 — Réussites de chapitre et duel d’Éla
Cartes de transition animées avec accès au chapitre suivant après sauvegarde,
bruitages de pas moins intrusifs et duel arcade avec mise en scène non graphique.
Voir [préversion Sprint 19](docs/SPRINT19_PREVIEW.md). La branche
`preview/sprint-19-gameplay` prépare Windows, Web et captures sans publication
automatique. Validation humaine obligatoire.

### Sprint 20 — Le chemin de David
Parcours visuel des cinq chapitres, découverte cinématographique facultative,
réactions des personnages et tableau final du duel. Voir
[préversion Sprint 20](docs/SPRINT20_PREVIEW.md). La branche empilée
`preview/sprint-20-journey` exporte Windows, Web et captures sans publication
automatique. Validation humaine des Sprints 19 et 20 requise.

### Sprint 21 — Un cœur selon Dieu
Deux chapitres supplémentaires : l'amitié avec Jonathan et David épargne Saül.
Progression à sept chapitres, migration des sauvegardes de progression
historiques vers v4 à la prochaine réussite. Voir [préversion Sprint 21](docs/SPRINT21_PREVIEW.md).
La branche empilée `preview/sprint-21-character` prépare Windows, Web et captures,
sans publication automatique.

### Sprint 22 — Le roi au service des autres
Deux nouveaux chapitres : responsabilité de David et bonté envers Mephibosheth.
La progression et la carte passent à neuf chapitres ; les sauvegardes v1–v4
restent lisibles (écriture v5). Voir [préversion Sprint 22](docs/SPRINT22_PREVIEW.md).
Les exports et captures sont préparés sur `preview/sprint-22-kingdom` pour validation humaine.

### Sprint 23 — Vérité, grâce et transmission
Trois chapitres supplémentaires : Nathan et David, Un cœur renouvelé (Psaume 51),
et David transmet à Salomon. La carte et les sauvegardes passent à douze chapitres.
Les versions 1 à 5 restent lisibles ; les nouvelles écritures utilisent le schéma 6.
Voir [préversion Sprint 23](docs/SPRINT23_PREVIEW.md). La branche
`preview/sprint-23-legacy` prépare les exports Windows et Web, sans publication automatique.

### Sprint 24 — Identité des personnages
Les douze chapitres utilisent désormais une direction visuelle adaptée aux
stades de vie de David, avec un casting différencié et des réactions de dialogue.
Voir [préversion Sprint 24](docs/SPRINT24_PREVIEW.md). Les modèles CC0 existants
sont conservés ; la progression et le moteur de jeu restent inchangés.

### Sprint 25 — Immersion et direction artistique
La branche empilée `preview/sprint-25-immersion` retravaille la lumière,
les détails des décors, les textiles et la présentation des conversations.
Voir [préversion Sprint 25](docs/SPRINT25_PREVIEW.md). Les douze chapitres et
les sauvegardes restent inchangés. Validation humaine avant fusion/publication.
