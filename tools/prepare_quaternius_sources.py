"""Extract only glTF assets needed by assemble_quaternius_cast.py into a private workdir."""
import argparse
import pathlib
import shutil
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("outfits", type=pathlib.Path)
parser.add_argument("base", type=pathlib.Path)
parser.add_argument("animation", type=pathlib.Path)
parser.add_argument("target", type=pathlib.Path)
args = parser.parse_args()
target = args.target.resolve()
for folder in ("base", "hair", "anim", "outfit", "output"):
    (target / folder).mkdir(parents=True, exist_ok=True)

def extract(source, select):
    with zipfile.ZipFile(source) as archive:
        for entry in archive.infolist():
            if entry.is_dir():
                continue
            folder = select(entry.filename)
            if folder:
                with archive.open(entry) as src, open(target / folder / pathlib.PurePosixPath(entry.filename).name, "wb") as dest:
                    shutil.copyfileobj(src, dest)

extract(args.outfits, lambda n: "outfit" if "/Exports/glTF (Godot-Unreal)/Outfits/" in n and "/Legacy/" not in n and any(x in n for x in ("Male_Peasant", "Female_Peasant", "T_Peasant")) else None)
extract(args.base, lambda n: "base" if "Base Characters/Godot - UE/" in n else "hair" if "Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/" in n else None)
extract(args.animation, lambda n: "anim" if n.endswith("/UAL1_Standard.glb") else None)
for source, dest in (("T_Hair_1_Normal.png", "T_Hair_1_Normal_png.png"), ("T_Eye_Normal.png", "T_Eye_Normal_png.png")):
    # The supplied glTF references these alias names that are absent from its archive.
    shutil.copyfile(target / "base" / source, target / "base" / dest)
print(target)
