# QST-01 — Moteur de quêtes configurable (proposition à valider)

## Contrat et intégration
`resources/quests/chapter_one_rules.tres` expose, pour chaque étape, un identifiant unique, des seuils de brebis recrutées/proches, la présence requise au repère et l'étape suivante. Une étape terminale explicite ne possède aucune transition. Le script Resource `quest_rules.gd` valide les types, les bornes, l'ordre et les identifiants. Le modèle copie cette configuration à sa création : changement de ressource = nouvelle instance de chapitre. Le moteur ne connaît aucune scène, caméra, interface ou position 3D.

Les constantes publiques `Stage`, `TITLES`, `HINTS`, la propriété `stage` et `evaluate(recruited, nearby, at_goal) -> bool` restent compatibles avec ChapterOne. Les entrées impossibles sont refusées sans progression ; une transition au plus est effectuée par appel. Les nouveaux signaux `objective_changed(previous_stage, next_stage)` et `chapter_completed()` peuvent alimenter une interface sans dépendance de rendu. Ils ne sont pas encore connectés à d'autres systèmes.

`restore_stage(saved_stage: int) -> bool` restaure uniquement un indice valide, sans rejouer les signaux d'accomplissement. Le futur service CORE-04 doit valider chapitre, version, position et troupeau avant de l'appeler ; les sauvegardes disque et la reconstruction du monde ne font pas partie de cette PR. L'écriture directe de stage reste compatible pour les valeurs valides et ignore les indices hors limites ; les futurs systèmes doivent préférer restore_stage pour la reprise. Un contenu de règles invalide bloque la progression (fail-closed) et `has_valid_rules()` permet son diagnostic.

## Narration et vision
Les cinq objectifs et tous les titres/consignes existants sont conservés sans changement. La fiction pédagogique du premier chapitre reste distincte des récits bibliques ; pas de nouvelles affirmations historiques, nouvelles citations ni jauge spirituelle. Validation finale d'Armel requise.

## Tests
- Godot 4.8.stable.official.6b1d9928d, Linux, headless.
- `godot --headless --path . --script res://tests/quest_engine.gd` : 42 contrôles réussis, 0 échec. Conditions positives et négatives pour chaque transition, décomptes impossibles, étape terminale, signaux uniques, reprise exacte des six étapes, règle configurable, instantané de ressource indépendant, graphe/valeur/identifiant invalides.
- Suite source existante `bash tests/run.sh` (import, démarrage, 23 contrôles smoke, parcours intégral automatisé) : code 0, aucun échec. Tests historiques exécutés en plus : gameplay 19/19, world 43/43, flock 12/12. Au total, 139 assertions plus le parcours complet, sans erreur script détectée.
- Aucun changement visuel ou d'asset ; pas de capture requise. Test de confort humain et validation narrative en attente, aucun test iPhone réel ni sauvegarde disque déclaré.
