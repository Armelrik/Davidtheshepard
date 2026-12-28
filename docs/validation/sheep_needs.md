# AI-04 — Besoins du troupeau (prototype, à valider)

Objectif : aider à observer et prendre soin de chaque brebis sans transformer le chapitre en jeu de survie. Aucun décès, dégâts, changement de vitesse, modification du recrutement, blocage de quête ou seuil spirituel. Ces jauges sont des mécaniques fictives, pas des données bibliques. Référence thématique : la responsabilité du berger, 1 Samuel 16:11 et la valeur de chaque brebis (Luc 15:3–7, thème distinct de l'époque de David).

## Contrat et fréquence

- `scripts/animals/sheep_needs.gd` modélise trois niveaux de satisfaction bornés [0, 100] : satiété (`satiety`), hydratation (`hydration`) et énergie (`energy`). 85 au départ, 100 signifie besoin satisfait. La state machine des brebis est indépendante.
- `scripts/animals/flock_needs_monitor.gd` surveille les `CharacterBody3D` instanciés par le chapitre, y compris les brebis non recrutées. Un état par `sheep_id` unique, sans stockage global. Les ID absents/invalides, doublons et corps supprimés sont ignorés.
- Un échantillon par seconde de temps physique simulé, pas de temps mural. `PROCESS_MODE_PAUSABLE` : ni évolution ni rattrapage du temps pendant une pause. Les états sont calculés dans le moniteur, jamais dans le HUD.
- Les zones ont un rayon horizontal de 12 m autour du centre des repères fourni par le chapitre, cohérent avec le rayon de regroupement des objectifs actuels ; la hauteur n'intervient pas. La vitesse planaire est issue de `get_real_velocity()` des corps (pas de vitesse de commande).
- Les taux ci-dessous sont provisoires et ajustables après playtests. Le modèle permet de remonter depuis zéro par simple restauration.

| Besoin | Restauration / seconde | Sinon / seconde |
|---|---:|---:|
| Satiété | +3 au pâturage | −0,20 |
| Hydratation | +4 à l'eau | −0,30 |
| Énergie | +2,5 à l'enclos si vitesse planaire ≤ 1 m/s | −0,10 si lente ; −0,25 en déplacement |

L'herbe et l'eau sont accessibles tant que le corps est dans la zone, sans animation bloquante ni arrêt forcé. Le repos exige d'être à l'enclos et de se déplacer lentement. Chaque brebis est indépendante. En dessous de 50, le besoin est signalé, sans conséquence punitive ; un compteur indique combien de brebis ont besoin d'aide. Le texte sur l'écran ne dépend pas exclusivement d'une couleur.

## Exemple d'intégration

Après création et ajout à la scène des brebis, créer le moniteur et l'ajouter comme enfant du chapitre :

```gdscript
const FlockNeedsMonitor := preload("res://scripts/animals/flock_needs_monitor.gd")
# Apres le spawn :
var needs_monitor := FlockNeedsMonitor.new()
needs_monitor.configure(sheep, PASTURE, WATER, PEN)
add_child(needs_monitor)
```

- `summary_text()` : texte français mis en cache et recalculé seulement aux échantillons ; « Brebis : tous les besoins couverts » ou « Brebis à aider : faim 2 · soif 2 · fatigue 1 ». Peut être lu à chaque mise à jour HUD ou propagé lors du signal `summary_changed(text)`.
- `needs_for(id)` : copie individuelle avec les clés `satiety`, `hydration`, `energy` ; dictionnaire vide si ID inconnu/corps disparu.
- `snapshot()` : copie des agrégats `count`, `hungry_count`, `thirsty_count`, `tired_count`, `average_satiety`, `average_hydration`, `average_energy`. Les moyennes n'effacent pas les difficultés individuelles : le compteur utilise chaque seuil séparément.
- `configure()` réinitialise les besoins lors d'un nouveau chapitre. Aucune sauvegarde de jauges dans cette préversion, aucune migration du checkpoint actuel.

## Vérification automatique ciblée

Godot 4.8 stable officiel, headless :

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/sheep_needs.gd
# SHEEP NEEDS RESULT: 29 checks, 0 failures
```

Tests de modèles purs et de physique dans un arbre réel : deltas/vitesses invalides, temps écoulé, trois restaurations isolées, saturation 0/100 et récupération depuis zéro, indépendance des copies, ID distincts et doublons, absence d'échantillon avant une seconde, restauration basée sur position réelle, pause effective du SceneTree, reprise, repos basé sur vitesse physique, compteurs, signal, absence de suppression, réinitialisation de moniteur, libération des corps. Le test peut accélérer une longue durée par appel direct à la mise à jour physique pour vérifier les seuils ; il ne prétend pas simuler un trajet de 200 s.

`tests/run.sh` découvre automatiquement ce test ; résultat de suite globale et intégration à confirmer par l'intégrateur sur la combinaison finale des branches.

## Validation humaine restante

- Jouer le parcours normal avec le troupeau et vérifier que le feedback n'incite pas à attendre inutilement dans chaque zone ; ajuster les taux/seuils et la lisibilité mobile si nécessaire.
- Vérifier visuellement les états quand le joueur s'éloigne des zones puis revient, vérification à l'enclos avec troupeau en marche puis arrêté.
- Mettre en pause un moment, puis reprendre ; les valeurs ne doivent pas prendre en compte le temps de pause.
- Aucun test de rendu ou export iPhone/Windows ciblé par ce module. Pas d'animation de faim/soif/repos ni d'indicateur individuel visuel ajouté ; l'affichage agrégé est destiné à guider sans surcharger le joueur. Pas de persistance.
- Validation humaine finale d'Armel requise ; pas de fusion automatique.
