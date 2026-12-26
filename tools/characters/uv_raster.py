# uv_raster - fast triangle drawing in numpy + numba: interpolates per-corner values over a picture. Used to know which
# place on the body every texel of a garment / skin texture belongs to (so dirt, stubble and fading can be painted by
# place), and for the quick turntable previews. Used by cast_textures.py, build_cast.py.
import numba
import numpy as np


@numba.njit(cache=True)
def _draw(xy, z, val, h, w, out, depth):
    for t in range(xy.shape[0]):
        x0, y0, x1, y1, x2, y2 = xy[t, 0, 0], xy[t, 0, 1], xy[t, 1, 0], xy[t, 1, 1], xy[t, 2, 0], xy[t, 2, 1]
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for j in range(max(int(np.floor(min(y0, y1, y2))), 0), min(int(np.ceil(max(y0, y1, y2))) + 1, h)):
            for i in range(max(int(np.floor(min(x0, x1, x2))), 0), min(int(np.ceil(max(x0, x1, x2))) + 1, w)):
                px, py = i + 0.5, j + 0.5
                b = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / area
                c = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / area
                a = 1 - b - c
                if a < -0.02 or b < -0.02 or c < -0.02:
                    continue
                d = a * z[t, 0] + b * z[t, 1] + c * z[t, 2]
                if d > depth[j, i]:
                    depth[j, i] = d
                    for k in range(val.shape[2]):
                        out[j, i, k] = a * val[t, 0, k] + b * val[t, 1, k] + c * val[t, 2, k]


def draw(xy, val, size, z=None):
    """xy (triangles, 3, 2) pixels, val (triangles, 3, k), size (h, w). Returns (picture (h, w, k), drawn mask)."""
    h, w = size
    out = np.zeros((h, w, val.shape[2]), np.float32)
    depth = np.full((h, w), -1e9, np.float32)
    _draw(np.asarray(xy, np.float64), np.zeros(xy.shape[:2]) if z is None else np.asarray(z, np.float64),
          np.asarray(val, np.float64), h, w, out, depth)
    return out, depth > -1e8


def uv_map(uv_tri, val_tri, n):
    """Values over an n x n texture; uv origin bottom left (as in OBJ / FBX)."""
    return draw(np.stack([uv_tri[..., 0] * n, (1 - uv_tri[..., 1]) * n], -1), val_tri, (n, n))
