# QST-02 — Système de dialogues
- **Agent** : Narrative
- **État initial** : À faire (non validé humainement)
- **Dépendances** : QST-01, PLY-04
- **Périmètre** : resources/dialogues/; scripts/narrative/
- **Branche** : feat/qst-02-<slug>

## Objectif
Afficher dialogues concis et références optionnelles.

## Critères d'acceptation

- [ ] Dialogue avançable et fermable au clavier/tactile.
- [ ] Identifiants et localisation FR séparés du code.
- [ ] Invention distinguée de citation ; validation éditoriale.

## Tests à fournir
Test ouverture, fermeture, saut, chaînes manquantes.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
