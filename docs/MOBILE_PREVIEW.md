# Démo mobile Web – préversion
Ouvrir le lien de la démo dans Safari sur iPhone récent, idéalement en paysage. Joystick à gauche pour marcher, glissement à droite pour la caméra, Appeler pour rassembler, +/− pour zoomer, Nord pour recentrer et Rejouer pour redémarrer. Les commandes PC restent disponibles. Le chapitre et les références bibliques sont inchangés.

Le preset Web vise WebGL 2 / Compatibility, sans threads : pas de COOP/COEP requis. Ce n'est pas une application iOS native, ni une livraison TestFlight. Pas de compte, données personnelles ou achat demandé. Si le jeu ne charge pas, vérifier la connexion, la version de Safari et essayer après fermeture des autres onglets.

CI : le workflow Web exporte un artefact téléchargeable, puis tente GitHub Pages. Dans Settings → Pages → Build and deployment → Source, sélectionner GitHub Actions si nécessaire. Déployer depuis la branche de prévisualisation uniquement, sans fusion dans main. En local, utiliser un serveur HTTP, pas file:// (ex. python3 -m http.server 8000 --directory export/web).

Tests : import, démarrage headless et test du chapitre complet existants, tests simulés des entrées tactiles ajoutés, validation des fichiers exportés en CI. Essai réel sur Safari iPhone, taille du HUD en portrait, agrément et fluidité à valider par Armel. Le mode paysage est recommandé ; l'orientation système iOS n'est pas forcée par la version Web.

## Sprint 17 — gestes caméra
Les zones libres à droite permettent de faire pivoter avec un doigt et de
rapprocher/écarter deux doigts pour dézoomer/zoomer. Les boutons +/− et Nord
restent disponibles. Le joystick et le bouton d'action gardent leurs propres
doigts ; une interruption ou une pause relâche les entrées. Le menu Rejouer
demande confirmation dans un chapitre. Les gestes sont simulés en tests, pas
encore validés physiquement sur iPhone.
