# Sprint 6 — intégration
Godot 4.8.stable.official.6b1d9928d, Compatibility, Linux headless.
Tests ciblés : routines 16, poses 24, service 37, intégration 17. Tous réussis. Suite locale tests/run.sh : 624 vérifications, zéro échec, y compris le parcours complet ; le test service (37 vérifications) a été exécuté séparément car créé après le démarrage de la suite. La CI doit exécuter les deux ensemble.
Le test d'intégration instancie le chapitre réel, observe le mouvement des
villageois, utilise le routeur réel pour chacune des trois étapes du service,
vérifie l'indication HUD et l'absence de mutation de l'état principal, puis
vérifie les trois zones visuelles et la priorité de la marche.
Baisse des énergies soleil/ambiance de 0,62/0,72 à 0,48/0,52 en journée,
avec des seuils nocturnes de 0,30/0,40 ; cycle temporel inchangé.
Le test de pose et les tests de géométrie restent indépendants des déplacements.
Voir les journaux CI pour la suite complète, les exports Windows/Web, le
démarrage de l'exécutable et les captures réelles.

Limites : les NPC suivent des trajets locaux statiques non solides, sans
évitement dynamique. Les poses sont visuelles (pas de locomotion automatique
vers les ressources ni de nouveau squelette). La mission de panier est
facultative, sans persistance, sans score religieux, ni lien avec la progression
principale. Personnages et décor temporaires ; aucune licence d'actif tiers.
Tests synthétiques et headless : pas d'essai physique sur iPhone, pas de
mesure de FPS réelle, ni de validation artistique/théologique humaine.
Aucune fusion ou publication Pages automatique.
