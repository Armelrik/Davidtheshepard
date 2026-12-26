# CORE-04 — Sauvegarde locale versionnée
- **Agent** : Core
- **État initial** : À faire (non validé humainement)
- **Dépendances** : CORE-01, QST-01
- **Périmètre** : scripts/core/save_service.gd; tests/
- **Branche** : feat/core-04-<slug>

## Objectif
Restaurer la progression au dernier objectif validé.

## Critères d'acceptation

- [ ] JSON sous user:// avec version, chapitre, étape et réglages.
- [ ] Fichier absent/corrompu déclenche retour sûr et message.
- [ ] Écriture temporaire puis remplacement ; pas de données sensibles.

## Tests à fournir
Sauver/restaurer, fichier absent, JSON invalide, version inconnue.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
