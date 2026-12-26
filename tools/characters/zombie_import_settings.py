# zombie_import_settings - D-212: import settings for the zombie textures (edits their .import files, then run
# Godot --headless --path . --import). Baked look textures: VRAM compressed with mipmaps. The models' own Mixamo
# textures came in LOSSLESS (ch10: 8 at 4096 px = ~85 MB of video memory each): normals are still used, so compressed at
# up to 2048; the rest is only a fallback once a look is baked, so compressed at 512.
# Run: python tools/characters/zombie_import_settings.py   Depends on: nothing (files may be missing).
import glob, os, re

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters", "mixamo")
NORMALS = ["Ch10_nonPBR_6", "Ch10_nonPBR_7", "Parasite L Starkie_3", "Warrok W Kurniawan_2", "Warzombie F Pedroso_2",
           "Zombiegirl W Kurniawan_3", "copzombie_l_actisdato_2"]
MODELS = ["Ch10_nonPBR", "Parasite L Starkie", "Warrok W Kurniawan", "Warzombie F Pedroso", "Zombiegirl W Kurniawan", "copzombie_l_actisdato"]


def patch(path, **kv):
    s = old = open(path, encoding="utf-8").read()
    for k, v in kv.items():
        s = re.sub(r"(?m)^%s=.*$" % re.escape(k.replace("__", "/")), "%s=%s" % (k.replace("__", "/"), v), s)
    if s != old:
        open(path, "w", encoding="utf-8", newline="\n").write(s)
        print("changed", os.path.basename(path))


for f in glob.glob(os.path.join(BASE, "look", "*.png.import")):
    patch(f, compress__mode=2, compress__high_quality="false" if "_normal" in f else "true",
          mipmaps__generate="true", detect_3d__compress_to=0, compress__normal_map=1 if "_normal" in f else 0)
for m in MODELS:
    for f in glob.glob(os.path.join(BASE, "characters", glob.escape(m) + "_*.png.import")):
        n = os.path.basename(f)[:-len(".png.import")] in NORMALS
        patch(f, compress__mode=2, compress__normal_map=1 if n else 0, mipmaps__generate="true",
              process__size_limit=2048 if n else 512, detect_3d__compress_to=0)
