# Architecture technique 0.1

## Environnement et arborescence
Godot 4.8 standard, GDScript, Compatibility, PC ; simulation locale hors ligne.
```text
project.godot
scenes/{world,player,animals,ui}/
scripts/{world,player,animals,core,ui}/
assets/                  # aucun tiers inclus
docs/                    # contrats, backlog, prompts
tests/smoke.gd           # tests sans plugin
.github/workflows/       # validation headless
```
Les fichiers de ressources/dialogues, sauvegarde, audio, input tactile et export seront ajoutés par leurs tickets. Les scènes sont instanciables ; la carte est générée en _ready de ChapterOne pour éviter les dépendances d'assets.

## Runtime et API réellement implémentée
```text
ChapterOne (Node3D)
  ├─ StaticBody3D : sol, limites et abri
  ├─ David (CharacterBody3D) -- flock_called(Vector3) --> ChapterOne.call_flock
  ├─ Sheep ×10 (CharacterBody3D) ← recruit(player)
  ├─ Camera3D
  ├─ HUD (CanvasLayer) ← refresh(title,hint,recruited,direction,complete)
  └─ Beacon (Node3D)
ChapterOne → ChapterState.evaluate(recruited,nearby,at_goal) → transition
```
| Module | Interface | Invariants |
|---|---|---|
| controls.gd | static install() | actions move_left/right/forward/back, call_flock, restart ; idempotent |
| player.gd | flock_called(origin: Vector3), speed | ne dépend pas des brebis ; collision sol |
| sheep.gd | sheep_id, following, recruit(player: Node3D) | IDs 0–9 uniques, appel local, following monotone pour le prototype |
| chapter_state.gd | stage, evaluate(recruited:int,nearby:int,at_goal:bool)->bool | progression GATHER, PASTURE, WATER, LOST, RETURN, COMPLETE ; terminal idempotent |
| chapter_one.gd | call_flock(), current_goal(), recruited_count(), advance_objective(), refresh_hud() | compose l'expérience ; aucune écriture directe du HUD par animal |
| hud.gd | refresh(...) | présentation seule ; pas de mutation état |
| geometry.gd | mesh/box/sph/cylinder | primitives originales, matériau par instance |

Les coordonnées sont en mètres ; nord = -Z, droite/est = +X, Y vertical. Caméra plus haute au +Z. Layers : 1 monde, 2 joueur, 3 brebis (valeur bit 4). Masques joueur/brebis = monde uniquement, évite blocages par foule. En conséquence les brebis peuvent se chevaucher ; améliorer via séparation/navigation (AI).
La scène est une carte plate stylisée, pas de NavigationMesh. La logique d'animaux utilise poursuite directe vers offsets de formation ; pas de contournement intelligent actuellement. Les décors non solides sont assumés ; les hitboxes importantes sont sol, limites, abri.

## Évolution proposée (contrats à faire approuver avant implémentation)
- QuestEngine : ressources QuestDefinition(id, description_key, conditions, next_id), signal objective_changed et chapter_completed ; isoler chapitre orchestration.
- FlockController : signal sheep_recruited(id), query count, sheep state machine IDLE/GRAZE/FOLLOW/DRINK/LOST/REST. Remplacer la poursuite directe par NavigationAgent3D et éviter les obstacles via zones nav.
- SaveService : `user://save_v1.json`, version entière, chapter_id, milestone, sheep IDs, player position, réglages ; validation et conversion, sauvegarde atomique via fichier temporaire, aucun secret.
- Input : actions communes aux claviers, manettes, mobile ; interface TouchInput émet actions, pas de script player parallèle.
- AudioService : SFX + ambience, bus Master/Music/SFX, volumes sauvegardés ; silence fonctionnel acceptable.
- Data : dialogues à identifiants, traduction FR/EN séparée, aucune référence circulaire. Ne pas migrer sous pression d'un autre agent.

## Git et versionnement
main = validé ; branche feat/<ticket>-<slug> depuis main ; une PR par ticket, CI manuelle/automatique selon quota, review QA et humain avant merge. Pas de force-push, pas d'auto-merge. Nommage snake_case fichiers/actions ; noms Node PascalCase. Conserver .uid, ignorer .godot et exports. Toute mise à jour de contrat : documenter version, migration, tests et coordination.

## Préversion Sprint 5 : évolution de composition
La description 0.1 ci-dessus est l'historique du Starter Kit. Le chapitre
compose désormais la carte instanciée, le HUD, la caméra, les dialogues,
la sauvegarde et les contrôles tactiles. S5 ajoute :
- `ObstacleNavigation` : graphe de visibilité planaire partagé par scène,
  construit sur les collisions statiques de type boîte ; `ObstacleRoute`
  garde un itinéraire par brebis et passe les points de passage à la
  physique existante. Pas de NavigationAgent3D/navmesh dans cette version.
- `FlockNeedsMonitor` : observe les dix corps (position et vitesse réelle)
  à 1 Hz, émet une synthèse en lecture seule vers ChapterOne, qui alimente le
  HUD. Repos, eau et pâturage modifient seulement les besoins transitoires ;
  aucun effet sur la progression, la vitesse ni la survie.
- `ShepherdJournal` : CanvasLayer indépendant, alimenté par le stage
  courant (y compris restauration), propriétaire de sa propre pause.
  Ressource FR séparée, sans score ni écriture de sauvegarde.
Les états de quête conservent leur API. Les deux modules transitoires sont
réinitialisés au redémarrage ; les pages du carnet découlent du stage chargé.

## Préversion Sprint 13 — présentation indépendante
`ChapterPresentation.install(chapter, actor, chapter_number)` ajoute une
seule fois un habillage d'ouverture non modal et l'environnement sonore
à la scène courante, après contrôle d'accès et restauration éventuelle.
L'habillage n'a aucune autorité sur les quêtes, la physique ni la sauvegarde.
Les scènes de test non courantes restent silencieuses. Le bouton Son de la
pause contrôle le mute global Master pour la session en cours ; pas de
changement de format de sauvegarde. Aucun nouvel actif externe ni musique.

### Sprint 14 — Services facultatifs et vie locale
Les activités facultatives du hameau restent des modules de session séparés
et utilisent le routeur de proximité existant. L'état du chapitre principal,
les checkpoints et la progression des niveaux n'en dépendent pas. Les détails
visuels du hameau ne changent pas le réseau de collisions de navigation.

### Sprint 15 — Exploration, repos et objets de service
Les points facultatifs utilisent le routeur d'interaction et le présentateur
modal existants. Leur état est limité à la session, sans dépendance de la
progression principale. Le sac de service est une projection en lecture seule
des phases des deux services existants (panier et cruche). Il ne modifie ni
l'inventaire des autres chapitres ni le format des sauvegardes.

### Sprint 18 — Réflexion et accueil
Les introductions et le carnet enrichissent uniquement la présentation.
`HospitalityService` instancié par ChapterOne contrôle les quatre phases
locales OFFER/FETCH/SHARE/COMPLETE ; deux cibles utilisent le routeur de
proximité. Le passage OFFER et SHARE nécessite une clôture de dialogue
confirmée ; la prise de pain masque l'objet à son emplacement. La session
ne modifie ni sauvegarde, ni état des objectifs ou des deux autres services.
Aucune nouvelle collision ; la géométrie du voyageur réutilise le modèle
CC0 du village et dispose d'une représentation originale de secours.

### Sprint 22 — Progression du royaume
Le service de progression passe au schéma v5, neuf chapitres. Les empreintes
v1/v2/v3/v4 restent lisibles avec respectivement 1/3/4/6 drapeaux et sont
complétées uniquement en mémoire jusqu'à une réussite validée. Les drapeaux
sont strictement séquentiels. Les deux nouvelles scènes conservent le routeur
d'interaction, les dialogues, la pause et la présentation commune ; leur
inventaire et leurs tâches restent liés à la session.

### Sprint 23 — Douze chapitres
Progression v6 : onze drapeaux strictement séquentiels, lire v1–v5 sans écriture
au chargement et migrer lors d'une réussite. Les scénarios 10–12 composent les
systèmes existants (présentateur, interaction, caméra, pause, transition).
La carte serpente en deux rangées de six ; les cartes d'ouverture et de
transition restent des projections de l'état, sans autorité de sauvegarde.

### Sprint 24 — Présentation des personnages
Les scènes définissent `player.life_stage` avant la première insertion du
personnage. Les variantes sont purement visuelles, indépendantes de la
progression enregistrée ; le retour à un chapitre précédent rétablit son stade
naturel. Les overrides de matériaux sont locaux à chaque instance. Les
réactions de dialogue préservent l'autorité du présentateur et de la pause.

### Sprint 25 — Immersion sans changement de gameplay
- `RoyalLighting` est une présentation cosmétique par scène, appliquée
  après l'initialisation des cartes des chapitres 8–12. Aucun nouveau
  projecteur, passage de post-traitement ou dépendance de gameplay.
- `CourtCraftDetails` regroupe les détails décoratifs déterministes par
  famille de matériaux via MultiMesh. Les colliders et cibles restent
  aux cartes et chapitres ; les détails n'ont aucune autorité physique.
- `DialoguePresenter` conserve ses signaux et la pause modale, mais
  présente les répliques dans un panneau inférieur redimensionnable.
  Les balises d'auteur existantes distinguent récit, fiction et réflexion.
- `ChapterCinematic` conserve le parcours optionnel et restitue la caméra
  et la pause ; les thèmes existants et la progression temporelle sont
  présentés sans modifier ni évaluer la foi ou la progression de quête.
