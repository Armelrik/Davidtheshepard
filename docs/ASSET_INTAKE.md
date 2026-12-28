# Réception des modèles 3D — Melrik Studio

Le projet garde ses scènes de gameplay et ses collisions indépendantes des
modèles visuels. Les noms et licences des nouveaux packs ne sont pas présumés.
Les ressources propriétaires ne seront jamais ajoutées au dépôt public sans
autorisation explicite ET licence permettant la redistribution des sources.

## Livraison souhaitée
- Archive originale ZIP, licence (README/LICENSE ou lien officiel), nom du pack,
  version, auteur et provenance.
- Modèles en GLB/glTF préférés ; FBX ou .blend acceptables avec textures et
  éventuels fichiers de licence. Ne pas aplatir l'arborescence.
- Pour chaque animal/personnage : squelette, animations in-place (idle, marche,
  course, éventuellement interaction, repos, boire, brouter) et textures.
- Pour les décors : arbres méditerranéens, herbes, rochers, jarres, tissus,
  façades de pierre, maisons sobres, tentes. Éviter les motifs modernes ou
  manifestement médiévaux dans les scènes antiques.

## Contrôle avant intégration
1. Examiner archive, formats, attribution et droit de redistribution ; ne pas
   committer les sources payantes et ne pas inclure de nouveaux assets non validés.
2. Examiner l'orientation, l'échelle (mètres), les UV, matériaux, textures,
   nombre de triangles, os et clips. Éviter textures 4K ou matériaux coûteux
   pour mobile ; budget à fixer par measurements réelles, pas de seuil garanti.
3. Préparer une scène visuelle par asset, sans collision/script/caméra/lumière
   importés non contrôlés. Les collisions restent dans les scènes de gameplay.
4. Mapper les clips, vérifier les transitions in-place et l'alignement au sol.
   Le RiggedVisualDriver conserve une solution de repli pour David.
   Les futures brebis importées devront respecter le contrat de poses de soin.
5. Contrôler lisibilité des personnages et objectifs dans chacun des chapitres,
   cohérence avec la palette du Sprint 11, rendu Compatibility, coût Web/mobile.
6. Importer et lancer les tests, comparer captures et documenter attribution,
   limites et validation humaine. Ne publier que les fichiers autorisés.

Le pack Fab payant reste exclu des branches publiques. Les modèles déjà
présents et autorisés restent en place. Aucun nouveau pack n'est intégré dans
le Sprint 12.
