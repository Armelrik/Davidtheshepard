# Melrik Studio — Casting 3D prévalidation (Sprint 8)
Origine : Quaternius, packs **Modular Character Outfits - Fantasy [Standard]**, **Universal Base Characters [Standard]**, **Universal Animation Library [Standard]**. Licence CC0 1.0 (confirmée dans les trois ZIP fournis). https://quaternius.com · https://creativecommons.org/publicdomain/zero/1.0/
Modifications : découpe du corps sous les vêtements, adaptation des proportions de David, textures/recoloration, retarget des clips sans déplacement racine, bâton original skinné à la main droite. Modèles de village et cheveux/barbe dérivés des packs CC0. Textures 1024px David, 512px autres personnages. Les visages et vêtements sont des interprétations stylistiques, pas des reconstitutions historiques.
Le pack payant Frostscape n'est pas inclus.

## Reproduction (optionnelle, Blender 4.3)
Préparer les trois ZIP CC0 locaux avec :
```bash
python tools/prepare_quaternius_sources.py "<outfits.zip>" "<base.zip>" "<animation.zip>" /tmp/david-art
export DAVID_ASSET_WORKDIR=/tmp/david-art
for name in David Isaie Samuel Brother Villager Villageoise; do
  blender -b -t 3 -P tools/assemble_quaternius_cast.py -- "$name"
done
```
Les GLB autonomes se trouvent dans `$DAVID_ASSET_WORKDIR/output`. Les PNG extraits automatiquement par Godot ne sont pas inclus dans Git ; l'import les recrée depuis les GLB.
