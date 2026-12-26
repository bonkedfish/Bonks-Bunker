# dead_atlas - lays the UV islands of one person's skin, clothes, hair and eyes out in one picture, each island as big
# as it deserves (texels per metre x a weight: face first, soles last). Islands are only moved and scaled, never turned,
# so tangent normal maps can be copied over. Used by build_dead.py. Depends on: numpy, scipy, numba (uv_raster).
import numpy as np
from scipy.signal import fftconvolve
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from uv_raster import draw

CELL = 8   # pixels a packing cell


def islands(tri, uv):
    """Island number per triangle: triangles joined by a corner with the same vertex and UV."""
    key = np.column_stack([tri.reshape(-1), np.round(uv.reshape(-1, 2) * 8192).astype(np.int64)])
    _, inv = np.unique(key, axis=0, return_inverse=True)
    t = inv.reshape(-1, 3)
    e = np.concatenate([t[:, :2], t[:, 1:]])
    n = t.max() + 1
    lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), False)[1]
    return np.unique(lab[t[:, 0]], return_inverse=True)[1].reshape(-1)


def pack(charts, size):
    """charts: [uv (t, 3, 2) in metres]. Finds the largest common scale at which they all fit `size` (w, h) pixels.
    Returns (pixels per metre, [(x, y) offset in pixels per chart: pixel = uv * scale + offset])."""
    lo, hi, best = 100.0, 4000.0, None
    for _ in range(11):
        mid = (lo * hi) ** 0.5
        at = _try(charts, size, mid)
        if at is None:
            hi = mid
        else:
            lo, best = mid, (mid, at)
    assert best, "the islands don't fit"
    return best


def _try(charts, size, k):
    w, h = size[0] // CELL, size[1] // CELL
    full = np.zeros((h, w), np.float32)
    masks = []
    for uv in charts:
        q = uv * k / CELL
        o = np.floor(q.reshape(-1, 2).min(0)) - 1
        q = q - o
        d = np.ceil(q.reshape(-1, 2).max(0)).astype(int) + 2
        if d[0] > w or d[1] > h:
            return None
        big = draw(q * 4, np.zeros(q.shape[:2] + (1,)), (d[1] * 4, d[0] * 4))[1]
        m = big.reshape(d[1], 4, d[0], 4).any((1, 3))
        g = m.copy()   # half a cell of gutter
        g[1:] |= m[:-1]; g[:, 1:] |= m[:, :-1]
        masks.append((g.astype(np.float32), o))
    if sum(m.sum() for m, _ in masks) > w * h:
        return None
    out = [None] * len(charts)
    for i in sorted(range(len(charts)), key=lambda i: -masks[i][0].size):
        m, o = masks[i]
        hit = fftconvolve(full, m[::-1, ::-1], "valid") if m.size > 60 else _slide(full, m)
        free = np.argwhere(hit < 0.5)
        if not len(free):
            return None
        y, x = free[np.lexsort((free[:, 1], free[:, 0] + m.shape[0]))[0]]
        full[y:y + m.shape[0], x:x + m.shape[1]] += m
        out[i] = (np.array([x, y]) - o) * CELL
    return out


def _slide(full, m):
    out = np.zeros((full.shape[0] - m.shape[0] + 1, full.shape[1] - m.shape[1] + 1), np.float32)
    for y, x in np.argwhere(m > 0):
        out += full[y:y + out.shape[0], x:x + out.shape[1]]
    return out
