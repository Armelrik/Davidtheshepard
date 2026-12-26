# PLY-03 — Rapport de contribution Gameplay

**Statut :** tests automatisés réussis, en attente de revue QA et validation humaine.
**Base :** main `05fe17206f15475856083f7b847f661666a3d537`.

## Réalisation
- `scenes/player/david_visual.tscn` : silhouette low-poly éditable dans Godot, tenue ocre et écharpe bleu-gris, sacoche, sandales et bâton de berger. Le visage, les vêtements et les membres utilisent uniquement des primitives Godot et des couleurs originales.
- `scripts/player/david_visual.gd` : articulation des épaules, coudes, hanches, genoux et tête ; idle respirant, foulées selon la vitesse horizontale réelle et transition d'arrêt douce ; geste de l'appel superposé à la marche.
- `scenes/player/player.tscn` et `scripts/player/player.gd` : instanciation du rig, transmission de la vitesse réelle et de l'entrée d'appel ; vitesse, collision, commandes et signal `flock_called(origin: Vector3)` conservés.
- Cercle doré bref au sol, sans collision ni influence sur l'IA. C'est un retour visuel, pas une représentation exacte du rayon de recrutement.
- `tests/gameplay_player.gd` : validations dédiées.

**Provenance :** scènes, primitives, palettes et poses conçues spécifiquement pour le projet ; aucun modèle, texture, animation, police ni fichier tiers ajouté. Pas de licence d'un tiers requise pour le nouveau contenu. Le style et le costume restent une proposition artistique fictive.

## Tests réels exécutés (Godot 4.8.stable.official.6b1d9928d)

```bash
bash tests/run.sh
godot --headless --path . --fixed-fps 30 --script res://tests/gameplay_player.gd
godot --headless --path . --fixed-fps 60 --script res://tests/gameplay_player.gd
```

| Vérification | Résultat |
|---|---|
| Import éditeur sans interface | Réussi |
| Lancement 120 images | Réussi |
| Suite smoke existante | 23 contrôles, 0 échec |
| Parcours physique existant | 5 étapes, 0 échec |
| Test Gameplay à cadence simulée 30 | 19 contrôles, 0 échec |
| Test Gameplay à cadence simulée 60 | 19 contrôles, 0 échec |

Le test dédié vérifie notamment le vrai input d'appel (signal transmis exactement une fois), le geste, le cercle, la poursuite du mouvement pendant l'appel, l'obstacle et l'arrêt du cycle de marche, le changement de direction et le retour à l'idle. Aucun asset réseau utilisé.

## Limites et validation manuelle (Armel)
La cadence simulée headless n'établit pas le FPS réel. Aucun serveur d'affichage disponible (DISPLAY absent, Xvfb absent) : aucune capture graphique ni évaluation visuelle, esthétique ou de performance GPU réalisée.

- [ ] Ouvrir `scenes/player/david_visual.tscn` dans le moteur puis inspecter la silhouette et la lisibilité du bâton.
- [ ] F5 : observer David au repos, marcher, tourner, s'arrêter contre un obstacle.
- [ ] Tout en marchant, appuyer sur E/Espace : lever le bras, voir l'onde dorée sans bloquer la marche ; la consigne et le recrutement doivent rester corrects.
- [ ] Confirmer que le cercle s'estompe, que le geste revient naturellement, et que les couleurs du costume restent lisibles depuis la caméra.
- [ ] Mesurer les FPS réels sur le PC cible dès qu'une session graphique est disponible.
- [ ] Valider la direction artistique et l'intégration avant fusion.

Pas de modification de la carte, de l'IA, du scénario ou de la CI ; le test dédié est lançable séparément. Le test automatisé ne remplace pas l'approbation humaine.
