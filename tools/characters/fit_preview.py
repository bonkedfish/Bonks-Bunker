# fit_preview - quick shaded pictures of fitted clothes in the game's poses without Godot (a small z-buffer
# renderer): one colour per piece, so gaps, poke-through and folds stand out. Used by fit_outfits.py --preview.
# Depends on: numpy, numba, Pillow, garment.
import numba as nb
import numpy as np
from PIL import Image

import garment as ga

COLOURS = [(95, 110, 140), (70, 120, 190), (170, 170, 175), (150, 110, 80)]


@nb.njit(cache=True)
def _raster(p, n, c, w, h, img, zb):
    for t in range(p.shape[0]):
        a, b, d = p[t, 0], p[t, 1], p[t, 2]
        ar = (b[0] - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (b[1] - a[1])
        if abs(ar) < 1e-9:
            continue
        for y in range(max(0, int(min(a[1], b[1], d[1]))), min(h - 1, int(max(a[1], b[1], d[1])) + 1) + 1):
            for x in range(max(0, int(min(a[0], b[0], d[0]))), min(w - 1, int(max(a[0], b[0], d[0])) + 1) + 1):
                w1 = ((x - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (y - a[1])) / ar
                w2 = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / ar
                w0 = 1.0 - w1 - w2
                if w0 < -1e-6 or w1 < -1e-6 or w2 < -1e-6:
                    continue
                z = w0 * a[2] + w1 * b[2] + w2 * d[2]
                if z >= zb[y, x]:
                    continue
                zb[y, x] = z
                q = w0 * n[t, 0] + w1 * n[t, 1] + w2 * n[t, 2]
                l = (q[0] * 0.5 + q[1] * 0.62 + q[2] * 0.6) / (np.sqrt((q * q).sum()) + 1e-9)
                inside = q[2] < 0
                s = 0.25 + 0.75 * max(0.0, -l if inside else l)
                for k in range(3):
                    img[y, x, k] = c[k] * s * (0.35 if inside else 1.0)


def shot(objs, yaw, centre, span, w, h):
    img, zb = np.full((h, w, 3), 118.0), np.full((h, w), 1e9)
    c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    r = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
    for v, t, col in objs:
        q, n = (v - centre) @ r.T, ga.normals(v, t) @ r.T
        p = np.stack([q[:, 0] * h / span + w / 2, h / 2 - q[:, 1] * h / span, -q[:, 2]], 1)
        _raster(p[t], n[t], np.array(col, float), w, h, img, zb)
    return img.astype(np.uint8)


def sheet(path, worn, skin, body, poses=("settle", "idle", "walk_a", "run_a", "aim", "throw"), size=(330, 420)):
    rows = []
    chest = body.w[:, body.bones.index("spine_03")] > 0.5
    for pose in poses:
        xf = body.poses.get(pose)
        put = (lambda q: q.v) if xf is None else (lambda q: ga.skin(q.v, ga.blend(q.w, xf)))
        b = put(skin)
        centre = b[chest].mean(0) - [0, 0.12, 0]
        objs = [(b, ga.triangles(skin.faces)[0], (205, 160, 140))]
        objs += [(put(p), ga.triangles(p.faces)[0], COLOURS[k % 4]) for k, p in enumerate(worn)]
        rows.append(np.hstack([shot(objs, y, centre, 1.05, *size) for y in (0, 45, 90, 180)]))
    Image.fromarray(np.vstack([np.hstack(rows[i:i + 2]) for i in range(0, len(rows), 2)])).save(path)
