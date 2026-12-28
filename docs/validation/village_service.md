# QST-06 — Le panier de la potière (préversion)
**Non validé humainement.** Acte de service facultatif et fictif, situé dans
le hameau de Bethléem imaginé pour le jeu. Aucun détail de cette mission
n'est présenté comme un événement biblique.

## Parcours joueur
- Approcher la potière, entrée ouest du hameau, aux coordonnées (17, 0, 23).
  Utiliser E / Espace ou le bouton tactile Parler. La dernière page indique
  clairement le choix : Terminer accepte, Fermer laisse le joueur libre.
- Parler à la voisine, au sud du puits, en (23, 0, 31). Terminer son échange
  pour récupérer le panier. La présence du panier change visuellement ;
  pas d'inventaire physique ni d'animation de port dans cette préversion.
- Revenir à la potière et terminer la dernière conversation pour rapporter
  le panier. Le panier est visible auprès de la potière et non auprès de la
  voisine. Aucun gain de score, monnaie, foi ou expérience.
- Les interactions annulées restent rejouables, les étapes sont ordonnées,
  la fin est idempotente et les interactions du service redevenues inactives
  ne bloquent pas l'appel du troupeau. La mission n'affecte ni les cinq
  objectifs du chapitre ni la sauvegarde. Une nouvelle session la remet
  dans son état initial.

Les dialogues sont des textes originaux en français et apparaissent dans le
présentateur existant portant « DIALOGUE IMAGINÉ · FICTION PÉDAGOGIQUE ».
La référence Luc 16:10 apparaît hors dialogue pour la réflexion thématique,
sans mettre les paroles de Jésus anachroniquement dans la bouche de David.
La relecture biblique et le choix final du contenu restent à Armel.

## Intégration
Le chapitre peut instancier le contrôleur Node3D
`res://scripts/narrative/village_service.gd` après création du présentateur :
lui affecter `actor = player`, `presenter = dialogue_presenter`, puis
`add_child(service)`. Il possède deux cibles autonomes et n'ajoute pas
d'élément à la liste historique `villagers`. Les cibles réutilisent
`david_interactables` et le routeur de proximité de David (rayon 3 m),
sans demander de nouvelle commande. Les commandes de pause et de dialogue
sont conservées. `phase` prend les valeurs OFFER, COLLECT, RETURN, COMPLETE.
`status_text()` donne un objectif facultatif séparé ; `progress_changed`
signale chaque transition. Le code du module ne connaît pas ChapterState,
SaveService ou Sheep.

Deux silhouettes provisoires et le panier sont des primitives low-poly
originales, générées en GDScript ; pas d'assets tiers, de collision ajoutée
ni de service réseau. Les cibles sont statiques ; elles ne se déplacent pas.

## Vérification ciblée exécutée
Godot 4.8.stable.official.6b1d9928d, Linux headless, 60 ticks/s :
```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --check-only --script res://scripts/narrative/village_service.gd
godot --headless --path . --fixed-fps 60 --script res://tests/village_service.gd
```
Résultat final : **37 contrôles réussis, 0 échec.** La scène de test instancie
la carte, un vrai PlayerScene, le routeur et le présentateur de dialogue.
Contrôles : appel non intercepté au début, distance et identité, blocage
par pause externe, séquence et validation explicite, annulations/reprises,
interaction de jeu et toucher synthétique sur Parler et sur Terminer,
dialogue étranger sans effet, signal de transition, guidage, position et
visibilité du panier, non-répétition, réinitialisation. Un rayon physique
et un déplacement de David via les actions de jeu vérifient également
l'accès entre les deux cibles sur la carte actuelle.

Limites : pas de test sur téléphone physique ni de capture graphique locale
par cet agent ; les positions de David sont téléportées dans certaines
étapes du test pour isoler la séquence, hors test de déplacement réel.
Aucun test d'expérience humaine, d'accessibilité réelle ou d'acceptation
narrative. Contrôler les positions dans le monde, les indices visuels et
la lisibilité des textes sur petit écran à la revue intégrée. Tests de
régression complets et captures à lancer par l'intégrateur.
