# REL-01 — Export du premier prototype
- **Agent** : QA
- **État initial** : À faire (non validé humainement)
- **Dépendances** : QA-01
- **Périmètre** : .github/workflows/; export_presets.cfg; README.md
- **Branche** : feat/rel-01-<slug>

## Objectif
Préparer artefacts PC ; Android/iOS après QA-02.

## Critères d'acceptation

- [ ] Build Windows ou Linux reproductible, templates version alignée.
- [ ] Archive lancée sur machine propre ; CI fournit artefact.
- [ ] Aucune publication store sans validation humaine.

## Tests à fournir
Exporter, lancer sur machine propre, vérifier checksums et logs.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
