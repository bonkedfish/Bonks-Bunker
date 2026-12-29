# build_bikes.py (D-223) - makes the motorcycles' meshes: python3.13 build_bikes.py <out dir> [bike ids ...] (python with Blender's bpy). Writes <id>.bin / <id>.json for
# tools/vehicles/bake_bikes.tscn, which turns them into assets/bikes/<id>.res and data/vehicles/bike_points.json. --fast = few shadow rays.
import json, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bike_list as L
from bike_model import Model, write

IDS = ["dirt_250", "moto_450", "cafe_500", "sport_600", "cruiser_1200", "bagger_1700", "patrol_900"]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    out = args[0]
    os.makedirs(out, exist_ok=True)
    for i in args[1:] or IDS:
        t = time.time()
        ms = []
        for level in (2, 1, 0):
            m = Model(level)
            pts = getattr(L, i)(m)
            ms.append((m, pts))
        r = write(os.path.join(out, i), ms[0][0], ms[1][0], ms[2][0], ms[0][1], 14 if "--fast" in sys.argv else 56)
        near = sum(v for k, v in r.items() if k not in ("mid", "far"))
        print("%s near %d mid %d far %d  %.0f s  %s" % (i, near, r["mid"], r["far"], time.time() - t, {k: v for k, v in r.items()}))


main()
