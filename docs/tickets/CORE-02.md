# CORE-02 — Dépôt et règles de contribution
- **Agent** : Core
- **État initial** : Prototype livré (non validé humainement)
- **Dépendances** : CORE-01
- **Périmètre** : AGENTS.md; README.md; .gitignore; .github/
- **Branche** : feat/core-02-<slug>

## Objectif
Standardiser l'organisation Git et le contrôle des contributions.

## Critères d'acceptation

- [ ] Règles de propriété et branches documentées.
- [ ] Cache .godot et exports exclus ; UID conservés.
- [ ] PR inclut tests, limites et validation humaine.

## Tests à fournir
Inspecter git status après import ; revue humaine du modèle PR.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
