# build_stock.py (D-227) - makes the railway's meshes: python3 build_stock.py <out dir> [names ...] [--fast]. Writes <name>.bin / .json for tools/rail/bake_rail.tscn.
# Depends on: stock.py (cars), gear.py (ties, crossing gear, signals), wreckage.py, python with Blender's bpy.
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stock, gear, wreckage
from rail_model import finish

ALL = dict(gear.GEAR, **stock.CARS, **wreckage.WRECKAGE)
args = [a for a in sys.argv[1:] if not a.startswith("--")]
os.makedirs(args[0], exist_ok=True)
for name in args[1:] or ALL:
    t = time.time()
    fn, info = ALL[name]
    finish(name, fn, args[0], info, "--fast" in sys.argv)
    print("   %.0f s" % (time.time() - t), flush=True)
