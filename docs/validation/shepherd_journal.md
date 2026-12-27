# QST-03 — Carnet du berger (non validé humainement)

## Fonctionnalité et intention
Le bouton « Carnet · J », sous Pause, ou la touche J permet une lecture facultative. J, Échap ou Fermer reprend le jeu ; les flèches gauche/droite ou les boutons Précédent/Suivant parcourent les pages accessibles. Le carnet affiche d'abord le dernier jalon atteint. Il est disponible dès le début puis propose une réflexion nouvelle après chaque objectif concrètement réalisé. Il ne contient ni score spirituel, ni monnaie, ni récompense ou passage obligatoire. Lire ou ignorer le carnet ne change aucun état de quête, brebis ou sauvegarde.

| Étape disponible | Réflexion originale | Repère biblique |
|---|---|---|
| GATHER | Responsabilité confiée | 1 Samuel 16:11–13 |
| PASTURE (troupeau rassemblé) | Remarquer et rassembler | Luc 16:10 |
| WATER (pâturage atteint) | Accompagner | 1 Samuel 17:34–37 |
| LOST (eau atteinte) | Attention aux besoins | Luc 16:10 |
| RETURN (brebis retrouvée) | Chacun compte | Luc 15:3–7 |
| COMPLETE (enclos atteint) | Servir avec fidélité | Jean 10:11–18 |

Ces rapprochements sont thématiques et explicitement séparés (« Réflexion originale, hors du récit biblique », puis « À lire dans la Bible »). Les actes joués et les textes de réflexion sont imaginés, non présentés comme des événements attestés ou des citations. Les références aux paroles et paraboles de Jésus sont signalées comme postérieures à l'époque de David ; elles ne sont pas placées dans la bouche du personnage. Aucun engagement divin inventé. Voir aussi `docs/BIBLE_REFERENCES.md`. Armel doit relire et valider le contenu avant publication ; test de compréhension auprès de 4 joueurs sur 5 non réalisé.

## Contrat d'intégration
Créer une instance de `res://scripts/narrative/shepherd_journal.gd` après les overlays Pause et Dialogue (CanvasLayer 5). Appeler `journal.update_stage(stage: int)` lors de la composition du chapitre et dans le rafraîchissement du HUD après tout changement de quête/restauration. Les stages invalides sont ignorés, les mises à jour répétées sont idempotentes, une restauration à un stage inférieur retire les futures pages, et le carnet conserve uniquement son index de lecture durant la session. Pas de modification de la sauvegarde, du fichier de progression ou du schéma de quêtes. Les événements de jeu ne passent pas sous le modal ; seules les touches de navigation du carnet sont actives. L'ouverture est refusée si une autre fenêtre possède la pause du SceneTree ; la fermeture ne libère que celle acquise par le carnet.

## Tests exécutés
Godot **4.8.stable.official.6b1d9928d**, mode headless, GDScript.
- `godot --headless --path . --check-only --script res://scripts/narrative/shepherd_journal.gd` : réussi.
- `godot --headless --path . --fixed-fps 60 --script res://tests/shepherd_journal.gd` : **63 contrôles, 0 échec**.
- Ressources valides/invalides, disponibilité par jalon de progression, restauration, valeurs invalides, navigation bornée et absence de mutation de l'état.
- Ouverture, navigation et fermeture via événements clavier et tactile synthétiques, gestion des touches R/P/J/Échap, concurrence avec Pause et Dialogue, remise à zéro des mouvements et doigts, suppression du modal.
- Contrôles de géométrie des 6 pages, dimensions 1280×720 et 640×360 ; boutons distincts, accès Carnet/Pause sans recouvrement. Le test fait partie de la découverte automatique dans `tests/run.sh`.

Le test est un montage isolé des modaux et contrôles existants, sans capture du moteur graphique. Le banc de tests global et l'intégration finale sont à relancer par l'intégrateur après raccordement. Le rendu réellement affiché, le tactile sur un iPhone physique, VoiceOver, la manette et le portrait ne sont pas vérifiés. Procédure manuelle : faire les cinq objectifs, ouvrir J à chaque jalon, vérifier la nouvelle page et les pages précédentes, tester Fermer/Échap, ouvrir depuis une conversation ou une pause, reprendre puis charger un ancien checkpoint ; répéter avec les boutons sur téléphone en paysage.
