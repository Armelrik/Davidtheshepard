# QST-05 — Premier chapitre jouable
- **Agent** : Narrative
- **État initial** : Prototype livré (non validé humainement)
- **Dépendances** : QST-01, AI-03, WLD-01, UI-01
- **Périmètre** : ressources; intégration chapter_one.gd
- **Branche** : feat/qst-05-<slug>

## Objectif
Rendre toute la mission jouable de bout en bout.

## Critères d'acceptation

- [ ] Rassemblement → pâturage → eau → brebis → retour.
- [ ] Toutes les 10 brebis nécessaires au retour ; indication d'étape.
- [ ] Fin et relance disponibles.

## Tests à fournir
Playthrough headless ; 5 joueurs manuels ; correction des blocages.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
