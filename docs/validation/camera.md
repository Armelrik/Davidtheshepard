# PLY-02 — Caméra orientable, zoom et protection contre les obstacles

## Fonctionnalités
- Clic droit maintenu + mouvement souris : orbite horizontale et verticale. La molette règle le zoom (6,5 à 22 m). C revient à la vue par défaut, orientée nord.
- Contrôles de marche relatifs à la caméra, même vitesse et même signal E/Espace.
- Suivi amorti, inclinaison limitée, contrôle de collision par sphère (couche monde). Retrait immédiat de la caméra en cas d'obstacle solide, rétablissement progressif.
- Sensibilité configurable dans le script, sans menu de réglages à ce stade. HUD mis à jour avec les commandes.

## Validation
Godot 4.8 headless : 12 contrôles spécialisés (suivi, focus, stabilisation, limites de zoom, orbite, mouvement relatif, reset, obstacle, récupération, préservation de l'état de quête). La suite générale inclut désormais également les tests spécialisés du Sprint 1.
Le rendu, le confort visuel, la lisibilité et la manipulation réelle de la souris sont à valider sur Windows. Aucun test visuel ou GPU exécuté. Les décors non solides ne bloquent volontairement pas la caméra, et une vue rapprochée contre une paroi reste possible. Les directions de mission demeurent cardinales ; C recentre au nord pour s'orienter.
