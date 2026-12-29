# build_cars.py (D-225) - makes the cars' meshes: python3 build_cars.py <out dir> [names ...] [--fast]. A name is <body>.<state> ("sedan_80.closed") or a body (= all its states).
# Writes <body>.<state>.bin / .json for tools/vehicles/bake_cars.tscn. Depends on: car_fleet.py, car_model.py (python with Blender's bpy, shapely).
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import car_fleet as FL
from car_model import write


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    out = args[0]
    os.makedirs(out, exist_ok=True)
    fast = "--fast" in sys.argv
    for name in FL.names(args[1:]):
        t = time.time()
        lv, info = [], {}
        for level in (2, 1, 0):
            its, info2 = FL.make(name, level)
            lv.append(its)
            info = info2 if level == 2 else info
        r = write(os.path.join(out, name), lv[0], lv[1], lv[2], info, 12 if fast else 30)
        print("%-24s near %5d + glass %4d  mid %4d  far %4d   %.0f s" % (name, r["near"], r.get("glass", 0), r["mid"], r["far"], time.time() - t), flush=True)


main()
