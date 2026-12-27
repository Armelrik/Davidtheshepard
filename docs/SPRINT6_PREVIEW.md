# David le Berger — Sprint 6 : Bethléem vivant
Préversion Melrik Studio, à valider par Armel.

## Jouer
Windows : décompresser l'archive et lancer David_le_Berger.exe, sans Godot.
Web : servir les fichiers sous HTTP(S) et ouvrir index.html dans un navigateur.
Le Web utilise les contrôles tactiles ; il ne s'agit pas d'une application iOS native.

Les cinq objectifs restent les mêmes. E/Espace ou Appeler pour rassembler,
Parler près d'un personnage, J ou Carnet pour les réflexions. Le village est
explorable librement. Une petite mission de service permet d'aider une potière
à récupérer son panier : écouter sa demande, trouver la voisine, puis revenir.
Le joueur est libre de ne pas l'effectuer. Aucun score de foi, aucun effet sur
le chapitre principal, aucune récompense obligatoire. Les routines et les
poses de soin des brebis s'ajoutent à la simulation existante.

## Art et intégrité biblique
Les personnages et l'événement du service illustrent une fiction pédagogique ;
la scène n'est pas rapportée par la Bible. La responsabilité et le service
font écho à Luc 16:10, dans une lecture chrétienne distincte de l'époque de David.
Le cycle jour/nuit est adouci : éclairage direct et ambiant réduits pour limiter
le rendu surexposé. Les modèles et maillages originaux temporaires sont conservés
en attendant les futurs modèles riggés autorisés. Aucun actif tiers ajouté.

## Validation
Modules indépendants WLD-06, AI-06 et QST-06, intégration preview/sprint-6.
Pas de fusion dans main, pas de déploiement Pages automatique. CI : import,
suite de tests Godot, exports Windows et Web, lancement Windows, captures 3D.
Les états de la mission secondaire et les poses restent propres à la session.
Relecture théologique, essai humain et test tactile sur iPhone restent requis.
