# Game Design Document — David le Berger
Version 0.1 / préproduction · Studio Melrik · Responsable créatif : Armel

## Vision
Aventure 3D familiale, accessible dès environ 7 ans avec accompagnement possible ; PC d'abord, tablette/mobile ensuite. Public : familles, jeunes, écoles bibliques, joueurs curieux. Le jeu invite à vivre une responsabilité confiée et à comprendre la croissance de David avant le combat de Goliath. Ce n'est ni une simulation exhaustive de l'Ancien Testament, ni une récompense de la foi par des points.

**Promesse :** chaque brebis compte. La fidélité grandit dans la pratique, bien avant les exploits publics. Inspirations bibliques : 1 Samuel 16–17, Luc 16:10, Jean 10 ; détails documentés dans BIBLE_REFERENCES.

### Piliers
1. Prendre soin : rassembler, protéger, accompagner et retrouver.
2. Explorer : lire les repères, apprendre la topographie, résoudre de petits problèmes.
3. Grandir : apprendre par choix et conséquences compréhensibles, sans jauge arbitraire de spiritualité.
4. Contempler : paysages chaleureux, calme, découverte ; foi respectueuse, jamais forcée par publicité ou paiement.

## Boucle principale
Recevoir une responsabilité → observer la carte et les besoins → guider le troupeau → vérifier que chacun est présent → résoudre une difficulté → retour/réflexion → mission suivante.
Échec bienveillant : une brebis à distance ralentit la progression ; aucun game over punitif pour le chapitre 1. Indiquer quoi essayer, permettre de reprendre. Les références bibliques sont optionnelles et séparées des dialogues imaginés.

## Chapitre 1 : Fidèle dans les petites choses (vertical slice)
Terrain 84 m × 84 m, quatre repères : enclos sud, arbres nord, eau ouest, rochers est. David commence à l'enclos. 9 brebis proches et 1 isolée. ZQSD/WASD/flèches ; E/Espace appelle dans un rayon de 12 m. Les animaux suivent ; au pâturage puis à l'eau, neuf brebis doivent être proches du repère (12 m), David à ≤6 m. Retrouver la dixième puis rentrer à l'enclos avec les dix. Clôture narrative : rappel de la fidélité (paraphrase, références). R relance. Prototype 3–8 minutes estimées, durée à vérifier avec joueurs. Pas de chronomètre ni menace à ce stade.

| Étape | Tâche joueur | Retour |
|---|---|---|
| Rassembler | Appel proche | 9/10, nouvel objectif |
| Pâturage | Rejoindre arbres | Indication de l'eau |
| Eau | Conduire troupeau | Indication de brebis perdue |
| Retrouver | Explorer rochers, appeler | 10/10 |
| Retour | Revenir enclos avec dix | Écran de fin |
Le joueur peut recruter tôt la brebis isolée : la progression reste ordonnée, sans punition. Toutes les valeurs et placements sont provisoires.

## Expérience et direction artistique
3D stylisée low-poly, silhouettes lisibles, collines de Judée évoquées (pas de prétention photographique), palette vert sauge, calcaire beige-gris, bleu eau, lumière douce et neutre. David jeune, vêtements simples, bâton de berger non destiné au combat dans ce chapitre. Les moutons se distinguent du terrain. Caméra fixe en orientation et suiveuse pour accessibilité ; caméra orbitale possible plus tard. HUD lisible, une consigne principale, compteur et direction. Pas de versets inventés, pas de caricatures de cultures.
Audio futur : vent, pas, bêlements, ambiance instrumentale originale discrète et réglable ; pas d'assets tiers non autorisés.
Accessibilité : commandes remappables, texte ajustable, indicateurs couleur + forme/texte, pause, alternatives au son, pas de clignotements. À implémenter.

## Progression proposée (pas encore produite)
1. On me confie des brebis : fidélité.
2. Dans les collines : responsabilité et compassion, protéger par vigilance et actions non graphiques.
3. La harpe : musique, paix, service (production originale ; inspiration de 1 Samuel 16:14–23).
4. Une onction inattendue : récit de 1 Samuel 16:1–13 ; pas de « score d'onction ».
5. Le courage au service d'autrui : contexte de 1 Samuel 17, sans violence graphique, narration appropriée à l'âge.
L'ordre définitif des chapitres doit être validé au regard de la chronologie biblique ; une structure non linéaire sera explicitée si retenue.

## MVP vs hors périmètre
Prototype livré : déplacement, caméra, primitives, appels, cinq états de mission, HUD et tests. MVP cible : scène artisanale, animations, IA navigation/obstacles, dialogues, sauvegarde locale, pause, audio, export PC. Hors MVP : monde ouvert massif, multijoueur, achats intégrés, comptes cloud, PvP, combat complexe, portage consoles. Prioriser un chapitre complet et testé avant multiplication du contenu.

## Mesures de réussite (objectifs, pas résultats)
5 joueurs novices dont des familles volontaires ; 4/5 terminent sans aide excessive ; comprennent comment retrouver une brebis ; aucun blocage ; commandes compréhensibles dès 30 secondes ; 30 FPS minimum sur appareil cible convenu. Recueillir retours avec consentement, sans collecte d'enfants en ligne. Armel valide narration, gameplay et direction avant publication.

## Sprint 18 — Le caractère de Dieu dans les actions
Pilier transversal : montrer la fidélité, la bonté et la compassion de Dieu
à travers les gestes humains et imparfaits de David, sans assimiler David à
Jésus ni réduire la foi à une mécanique. Chaque chapitre ouvre avec une
réflexion pédagogique caractérisée (fidélité, humilité, service, compassion,
courage). Le carnet du premier chapitre relie les six étapes aux références
bibliques et à une question facultative pour la vie quotidienne.

Service facultatif : accueillir un voyageur qui a faim, prendre une portion
de pain sur le chemin, revenir la partager. Le besoin est exprimé par la
personne ; le joueur peut poursuivre sa route ou revenir plus tard. Ni
récompense chiffrée, ni coût, ni impact sur le troupeau ou les chapitres.
Les références néotestamentaires ne sont pas mises dans la bouche de David.

### Sprint 21 — Suite après Goliath (préversion)
6. **L'amitié avec Jonathan** : entraide concrète, coopération avec un compagnon contrôlé par le jeu, mission de service fictive (1 Samuel 18:1–4 ; 20:42).
7. **David épargne Saül** : exploration, choix narratif non violent et réflexion sur la miséricorde (1 Samuel 24). Ellipse narrative entre les deux chapitres. Une erreur permet de réfléchir et de réessayer, sans punition ni points de foi.

### Sprint 22 — Le règne et la bonté (préversion)
8. **David devient roi** : reconnaître la responsabilité, entendre les besoins et organiser des ressources limitées pour servir concrètement les habitants. 2 Samuel 5:1–5 ; les tâches de gestion constituent une adaptation pédagogique.
9. **La bonté envers Mephibosheth** : accueillir et honorer le fils de Jonathan, préparer sa place à table. 2 Samuel 9 ; l'hospitalité interactive est une adaptation respectueuse de sa dignité. Le parcours se termine par une réflexion, sans score religieux.

### Sprint 23 — Vérité, grâce et transmission (préversion)
10. **Nathan et David** : écouter la parabole, examiner les scènes symboliques, reconnaître la faute et ses conséquences. L'abus de pouvoir est rapporté, jamais incarné en gameplay ; le choix de dialogue permet de réfléchir, sans score religieux.
11. **Un cœur renouvelé** : jardin contemplatif, haltes de réflexion tirées du Psaume 51 et geste de soin distinct. Aucun rituel ni action ne déverrouille le pardon divin ; le chapitre suit une progression ludique, non spirituelle.
12. **David transmet à Salomon** : préparation de matériaux et transmission d'un plan pour illustrer l'héritage et la responsabilité. David ne construit pas le temple ; les activités sont une adaptation de 1 Chroniques 28–29.

### Sprint 24 — Identité et progression visuelle (préversion)
Le même David évolue visuellement au cours de l'aventure : jeune berger et
serviteur (1–7), roi (8–11), David vieillissant (12). Les stades sont des
interprétations artistiques et non des âges historiques mesurés. Les personnages
récurrents gardent une identité visuelle cohérente. Les expressions sont des
gestes discrets qui accompagnent les dialogues, sans influencer les choix.

### Sprint 25 — Immersion (préversion)
La qualité de lecture des scènes prime sur l'ajout de niveaux. La palette
adoucie et les détails de vie quotidienne restent des interprétations
artistiques. La caméra et la présentation donnent davantage de place au
cadre et aux personnages, sans changer l'ordre des événements ni leur sens.
Les haltes du Psaume 51 et la transmission à Salomon restent des temps de
réflexion, pas des points de foi, rites ou récompenses spirituelles.
