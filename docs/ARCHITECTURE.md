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
