"""LowerCaps - D-214: ball caps already baked into a dead_*.gltf come down over the forehead (hat() in build_dead.py does it for new
bodies). The rim and peak drop by DROP metres, the top stays, and the band widens a little so the skull stays inside.
Run once a file: python3 tools/characters/lower_caps.py assets/characters/dead/dead_farmer.gltf ... Depends on: numpy."""
import json
import os
import sys

import numpy as np

HAT, DROP, WIDER = 1, 0.024, 1.035


def view(g, raw, a, dtype, n):
    acc = g["accessors"][a]
    bv = g["bufferViews"][acc["bufferView"]]
    at = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    assert "byteStride" not in bv or bv["byteStride"] == n * np.dtype(dtype).itemsize
    return np.frombuffer(raw, dtype, acc["count"] * n, at).reshape(-1, n), acc


for path in sys.argv[1:]:
    g = json.load(open(path))
    if g.get("extras", {}).get("caps_lowered"):
        print(path, "done before")
        continue
    bin_path = os.path.join(os.path.dirname(path), g["buffers"][0]["uri"])
    raw = bytearray(open(bin_path, "rb").read())
    n = 0
    for m in g["meshes"]:
        for p in m["primitives"]:
            v, acc = view(g, raw, p["attributes"]["POSITION"], np.float32, 3)
            c, _ = view(g, raw, p["attributes"]["COLOR_0"], np.uint8, 4)
            mine = c[:, 0] == HAT
            if not mine.any():
                continue
            q = v[mine]
            top, rim = q[:, 1].max(), q[:, 1].min()
            print(path, int(mine.sum()), "vertices, height", q[:, 1].min().round(3), "-", top.round(3), "z", q[:, 2].min().round(3), q[:, 2].max().round(3))
            down = np.clip((top - q[:, 1]) / (top - rim), 0, 1)[:, None]
            mid = np.array([q[:, 0].mean(), 0, (np.percentile(q[:, 2], 1) + np.percentile(q[:, 2], 90)) / 2], np.float32)
            q[:, [0, 2]] = (q[:, [0, 2]] - mid[[0, 2]]) * (1 + (WIDER - 1) * down) + mid[[0, 2]]
            q[:, 1] -= DROP * np.minimum(down[:, 0] * 1.4, 1)
            v[mine] = q
            acc["min"], acc["max"] = v.min(0).tolist(), v.max(0).tolist()
            n += int(mine.sum())
    assert n, path + ": no cap"
    g.setdefault("extras", {})["caps_lowered"] = DROP
    open(bin_path, "wb").write(raw)
    json.dump(g, open(path, "w"), separators=(",", ":"))
