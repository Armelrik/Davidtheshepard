# QST-02 — Dialogues du hameau
Deux scènes facultatives, lignes françaises externalisées et identifiants
stables. Les paroles d'Isaï et de l'artisan sont des inventions pédagogiques,
pas des citations ou des événements attestés. Les références bibliques sont
présentées séparément. Armel valide le contenu.

Le routeur actuel reste responsable du choix entre appeler le troupeau et
parler à un PNJ proche (3 m). Les avatars d'Isaï et de l'artisan sont des
maillages provisoires originaux ; visual_override permet leur remplacement par
une PackedScene validée. Aucun modèle tiers ni licence externe.

Tests locaux Godot 4.8 : 35 contrôles du système de dialogue (touches,
événements tactiles simulés, données, pause et fermeture), 12 contrôles du
chapitre réel (PNJ proches, bouton contextuel, ouverture via l'action existante,
régression pause/restart, retour au troupeau). Les interactions et la pause
existantes passent également. Les contrôles tactiles réels de Safari et le
rendu sur appareil mobile restent à valider.
