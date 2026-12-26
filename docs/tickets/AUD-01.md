# AUD-01 — Ambiance sonore originale
- **Agent** : Audio
- **État initial** : À faire (non validé humainement)
- **Dépendances** : WLD-01, PLY-01
- **Périmètre** : assets/audio/; scripts/audio/
- **Branche** : feat/aud-01-<slug>

## Objectif
Ajouter sons de nature et interactions, sans musique copiée.

## Critères d'acceptation

- [ ] Pas, vent, bêlement et feedback non intrusifs.
- [ ] Bus Master/SFX/Music séparés et muet respecté.
- [ ] Chaque actif a origine/licence ou attestation originale.

## Tests à fournir
Test volume, mute, boucle, absence de clipping ; écoute humaine.
Exécuter aussi tests/run.sh et examiner les logs. En cas de changement visuel, fournir une capture ou expliquer pourquoi impossible.

## Livraison
PR ciblée, lien au ticket, liste des fichiers modifiés et des limites, validation QA, puis approbation explicite d'Armel. Ne pas fusionner automatiquement.
