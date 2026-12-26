# CORE-05 — Validation automatisée
- **Agent** : QA
- **État initial** : Prototype livré (non validé humainement)
- **Dépendances** : CORE-01, CORE-02
- **Périmètre** : tests/; .github/workflows/
- **Branche** : feat/core-05-<slug>

## Objectif
Rendre les régressions visibles avant chaque intégration.

## Critères d'acceptation

- [ ] Import et boot headless puis suites de tests.
- [ ] Une assertion en échec produit une sortie non nulle.
- [ ] Rapport CI téléchargeable ; logs sans secret.

## Tests à fournir
Tester localement succès/échec ; exécuter workflow GitHub.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
