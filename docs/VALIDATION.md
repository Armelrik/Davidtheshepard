# Rapport de validation — Starter Kit 0.1.0
Date : 26 décembre 2026. Environnement : Linux Godot 4.8.stable.official.6b1d9928d, mode headless, GDScript Compatibility.

## Résultats effectivement exécutés
- Import depuis le dossier projet en mode éditeur headless : réussi, pas d'erreur de script.
- Démarrage de la scène principale pendant 120 frames headless : réussi.
- `tests/smoke.gd` : 23 contrôles, 0 échec. États positifs et négatifs, instance de 10 brebis, commandes, sol, mouvement via Input.action_press, appel à portée, fin de chapitre, panneau de victoire. Certaines transitions utilisent des positions assignées pour rendre le test déterministe.
- `tests/playthrough.gd` : 5 étapes réussies, 0 échec. Le personnage se déplace via les actions Input ; le troupeau suit réellement avec sa physique. L'appel des brebis est déclenché par le signal prévu, pas par simulation de frappe clavier physique. Aucun déplacement téléporté dans cette suite.
- Contrôle du contenu ZIP : tous les fichiers attendus, 30 tickets, 8 rôles, aucun cache .godot ; extraction à tester sur la machine utilisateur.
Le script `tests/run.sh` exécute les deux suites, l'import et le boot. CI vérifie aussi la présence d'erreurs de script dans les logs.

## Non testé / limites
Pas de fenêtre graphique accessible : rendu, disposition du HUD, ombres, lisibilité, confort caméra et esthétique non évalués visuellement. Pas de playtest humain, test manette/tactile, performances GPU, export Windows/Linux/Android/iOS ou packaging commercial. Pas de templates d'export installés ; GitHub Actions configure validation, pas encore l'export binaire (ticket REL-01). Le workflow distant et le téléchargement de version doivent être vérifiés sur GitHub ; ne pas assimiler succès local à succès CI distant.
Les modèles sont des placeholders primitifs ; navigation directe sans évitement robuste et aucun audio, sauvegarde, dialogue, menu pause ou contrôles tactiles. Le prototype accepte recrutement anticipé. Les 10 brebis constituent une fiction pédagogique. Direction artistique, narration et cible d'âge provisoires. Ne pas publier sur une boutique avant validation humaine.

## Checklist Armel sur PC
- [ ] Importer project.godot et lancer F5 sans erreur.
- [ ] Confirmer que David, le sol et les brebis apparaissent ; tester résolution fenêtre et plein écran.
- [ ] Tester ZQSD, WASD, flèches et E/Espace ; vérifier les collisions.
- [ ] Appeler neuf brebis puis suivre repères ; attendre flock à chaque zone.
- [ ] Retrouver la dixième, retourner enclos, relancer R.
- [ ] Noter bugs avec capture et étapes de reproduction ; valider ou ajuster style et contenu spirituel.
- [ ] Confirmer résultats CI GitHub séparément.

## Préversion 0.2.0 — Sprint 15 (28 décembre 2026)
Le rapport ci-dessus concerne le Starter Kit historique. Les contrôles actuels
sont effectués par `tests/run.sh` (import, démarrage, parcours physique et
suites de régression), ainsi que les workflows d'export Windows/Web. La
branche de préversion fournit les journaux et 35 captures de la scène réelle.
Les captures ne constituent pas une validation artistique ; les tests sur
appareil physique, l'écoute sonore, le FPS et le playtest humain restent à faire.
