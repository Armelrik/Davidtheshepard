# AI-01 — Navigation planaire des brebis

## Comportement livré

- Dans la carte de terrain plat, les brebis contournent les quatre maisons
  solides du hameau, l'abri et les limites physiques. Le pâturage garde sa
  cible oscillante ; en formation, chaque brebis vise toujours son propre
  emplacement relatif au berger.
- La carte de navigation est construite au premier tick et partagée par les
  brebis d'une instance de chapitre. Elle lit les `CollisionShape3D` de type
  `BoxShape3D` des `StaticBody3D` du masque monde, exclut le sol des obstacles
  et déduit la limite praticable de son emprise. Les boîtes sont converties
  en rectangles englobants XZ, élargis de 0,80 m (rayon de collision 0,33 m
  inclus).
- Un graphe de visibilité relie les coins libres. Si la ligne directe est
  obstruée, Dijkstra choisit une route minimale dans le graphe. Les points
  de passage visibles sont simplifiés ; la route est conservée pendant le
  déplacement de la cible, avec nouvelle recherche espacée de 0,35 s en
  cas de route invalide ou de déplacement significatif du but.
- Les emplacements de formation inaccessibles sont projetés vers un bord
  libre. Si une brebis est dans la marge de sécurité (contact, séparation),
  elle en sort progressivement par la physique. Une route non trouvée
  entraîne un arrêt et une nouvelle tentative, jamais une téléportation.
- Séparation entre brebis et avec David, accélération/freinage, vitesse
  maximale de 9 m/s et `move_and_slide()` sont conservés. Une vitesse de
  détour de base réduite (4,5 m/s, avant répulsion) protège les virages.
  La contribution de séparation/anticipation est filtrée lorsqu'elle
  pointerait dans un obstacle proche.

## Validation

Test autonome, Godot 4.8.stable.official.6b1d9928d, Linux headless, 60 ticks/s :

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script res://tests/obstacle_navigation.gd
godot --headless --path . --fixed-fps 60 --script res://tests/flock_steering.gd
```

Le test parcourt les colliders de la vraie carte et conduit un véritable
`CharacterBody3D` de brebis de part et d'autre d'une maison et de l'abri.
Il vérifie un retour vers l'intérieur de la bordure pour une brebis dans
la marge de sécurité. Dans un deuxième monde, dix brebis traversent la
longueur d'un mur de 20 m en le contournant ; puis le chef fictif suit des
trajets successifs avec des arrêts, durant 18 000 ticks (5 minutes simulées).
La vitesse, le déplacement maximal entre ticks, la distance entre brebis
et les erreurs de formation sont mesurés. Ce chef de test n'est pas le
personnage jouable ; les tests historiques utilisent le vrai David.

**Résultat ciblé final : 16 contrôles réussis, 0 échec.**
- Maison : erreur d'arrivée 0,079 m, détour latéral 3,048 m.
- Abri : erreur d'arrivée 0,079 m, détour latéral 2,917 m.
- Récupération de bordure réussie.
- Dix brebis rassemblées au-delà de l'obstacle en 20 s simulées.
- 27 arrêts du chef durant le stress ; erreur de formation maximale aux
  arrêts 0,079 m ; aucune traversée d'obstacle ni sortie du sol.
- Déplacement horizontal maximum 0,1500 m/tick ; vitesse 9,000 m/s ;
  distance minimale entre centres des brebis 0,808 m (diamètre 0,66 m).
- Régression de formation antérieure : 12/12 contrôles réussis pendant le
  développement. Les résultats d'intégration et de la suite globale
  finale sont rapportés séparément par l'intégrateur.

## Limites et revue humaine restante

- Il ne s'agit **pas de NavigationAgent3D** ou de maillage de navigation.
  Le critère AI-01 imposant explicitement cette classe reste à réviser
  ou à approuver humainement ; le comportement de la carte actuelle a
  une implémentation plus simple et déterministe.
- Le cache suppose obstacles statiques, sol plan, masque monde partagé.
  Les boîtes tournées sont englobées conservativement. Pas de navigation
  dynamique, pentes, escaliers, portes ouvrantes, multilevel ou formes
  arbitraires. La topologie n'est pas recalculée après une modification
  du décor en cours de jeu. Aucun traitement spécifique de la foule dense
  en goulet très étroit ; la séparation est un steering, pas une garantie
  d'absence de recouvrement dans toutes les configurations possibles.
- Les marges peuvent empêcher un passage théoriquement praticable mais
  trop étroit pour le troupeau. Si une cible est totalement inaccessible,
  arrêt et nouvelle tentative ; pas de garantie de convergence.
- Tests headless : pas d'évaluation visuelle, pas de mesure FPS réelle
  navigateur/mobile/PC, pas de validation sur iPhone ni de test humain.
  À vérifier dans le jeu : appeler les neuf brebis, les conduire du nord
  au sud du hameau via les ruelles, contourner une maison et l'abri puis
  poursuivre les cinq missions. Vérifier les trajectoires et le rendu
  des virages, puis donner la validation à Armel.
