# Sprint 12 — Immersion
Préversion Godot 4.8 Compatibility, soumise à la validation humaine d'Armel.
Base : Sprint 11 (PR #25 encore ouverte lors du démarrage), branche de
préversion empilée pour conserver le chevron et la palette adoucie.

- Palais : reliefs de pierre, motifs tissés, colonnes, poteries, végétation
  des jardinières et fontaine ; 276 détails regroupés en 14 MultiMesh.
  Les 22 objets de collision existants sont conservés.
- Vallée : grille de terrain colorée par sommets, collines extérieures
  facettées, ruisseau continu, chemins, galets et végétation regroupée,
  campements enrichis ; 29 objets de collision conservés.
- Brebis : pelage crème plus neutre, respiration discrète, regard,
  mouvements dissociés des oreilles et de la queue. Les 2116 triangles
  par brebis sont inchangés ; trois appels de rendu supplémentaires par
  animal hors ombres. Aucun changement de l'IA ou des poses de soin.
- David oriente son visuel vers un interlocuteur ou l'objet lors d'une
  interaction acceptée ; le corps physique garde sa position et ses commandes.
- Dialogue, indications de villageois et retour d'interaction harmonisés avec
  la palette sauge/bleu-gris.
- Protocole d'intégration des futurs modèles : ASSET_INTAKE.md.

## Validation manuelle
Ouvrir project.godot dans Godot 4.8 et lancer F5. Pour Windows, décompresser
l'artefact de compilation et lancer David_le_Berger.exe. Pour Web, servir
l'export via HTTPS. Vérifier en jeu prolongé les mouvements des brebis,
la lisibilité des repères, le franchissement du ruisseau, les circulations
du palais et la lecture des dialogues. Refaire ces contrôles sur téléphone
physique ; aucune mesure FPS sur appareil réel n'est garantie.
Aucun nouveau modèle tiers, musique ou contenu narratif ajouté ; les décors
restent des interprétations stylisées et non des reconstitutions historiques.
Aucune fusion ni publication Pages automatique.

## Captures
Le workflow graphique exécute la scène Godot réelle en OpenGL logiciel.
Les 22 vues précédentes sont conservées et 3 sont ajoutées : troupeau,
cour du palais et ruisseau d'Éla (25 fichiers attendus).
Le code source, l'export Windows x64 et l'export Web sont des artefacts
distincts. Les résultats d'exécution de la CI doivent être consultés sur GitHub.
