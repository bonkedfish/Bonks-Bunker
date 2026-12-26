# cloth_settle - a small position-based cloth solver (XPBD): lets a garment fall into place on a posed body with
# gravity, friction and an air gap, so it drapes like fabric instead of a stiff shell. Deterministic; a 6000-vertex
# tee settles in seconds. Used by fit_outfits.py. Depends on: numpy, scipy, numba.
import numba as nb
import numpy as np
from scipy.spatial import cKDTree


@nb.njit(cache=True)
def _solve(x, w, ij, rest, comp, lam_dt2, only_long):
    for k in range(ij.shape[0]):
        a, b = ij[k, 0], ij[k, 1]
        ws = w[a] + w[b]
        if ws <= 0.0:
            continue
        dx, dy, dz = x[a, 0] - x[b, 0], x[a, 1] - x[b, 1], x[a, 2] - x[b, 2]
        l = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-12
        c = l - rest[k]
        if only_long[k] and c < 0.0:
            c *= 0.15
        s = c / (ws + comp[k] / lam_dt2) / l
        x[a, 0] -= w[a] * s * dx; x[a, 1] -= w[a] * s * dy; x[a, 2] -= w[a] * s * dz
        x[b, 0] += w[b] * s * dx; x[b, 1] += w[b] * s * dy; x[b, 2] += w[b] * s * dz


@nb.njit(cache=True)
def _collide(x, prev, w, near, bp, bn, dist_w, thick, mu, cling):
    for i in range(x.shape[0]):
        if w[i] <= 0.0:
            continue
        for q in range(near.shape[1]):
            j = near[i, q]
            d = 0.0
            for k in range(3):
                d += (x[i, k] - bp[j, k]) * bn[j, k]
            pen = thick[i] - d
            if pen <= 0.0:
                if q == 0 and cling[i] > 0.0:   # drawn down onto the surface
                    for k in range(3):
                        x[i, k] += bn[j, k] * pen * cling[i]
                continue
            if pen > 0.03:
                continue
            f = dist_w[i, q]
            for k in range(3):
                x[i, k] += bn[j, k] * pen * f
            # friction: hold back the slide along the surface since the last step
            vx = x[i, 0] - prev[i, 0]; vy = x[i, 1] - prev[i, 1]; vz = x[i, 2] - prev[i, 2]
            vn = vx * bn[j, 0] + vy * bn[j, 1] + vz * bn[j, 2]
            tx = vx - vn * bn[j, 0]; ty = vy - vn * bn[j, 1]; tz = vz - vn * bn[j, 2]
            tl = np.sqrt(tx * tx + ty * ty + tz * tz) + 1e-12
            s = min(1.0, mu * pen / tl) * f
            x[i, 0] -= tx * s; x[i, 1] -= ty * s; x[i, 2] -= tz * s


def constraints(faces):
    """Edges, quad diagonals (shear) and two-apart pairs (bending) of a mesh."""
    edges, diag, across = set(), set(), {}
    for f in faces:
        n = len(f)
        for k in range(n):
            a, b = int(f[k]), int(f[(k + 1) % n])
            e = (min(a, b), max(a, b))
            edges.add(e)
            across.setdefault(e, []).append([int(q) for q in f if q != a and q != b])
        if n == 4:
            diag.add((int(f[0]), int(f[2])))
            diag.add((int(f[1]), int(f[3])))
    nb_of = {}
    for a, b in edges:
        nb_of.setdefault(a, []).append(b)
        nb_of.setdefault(b, []).append(a)
    bend = set()
    fset = {}
    for fi, f in enumerate(faces):
        for v in f:
            fset.setdefault(int(v), set()).add(fi)
    for v, ns in nb_of.items():  # straight-through neighbours: they share no face
        for i in range(len(ns)):
            for j in range(i + 1, len(ns)):
                if not (fset[ns[i]] & fset[ns[j]]):
                    bend.add((min(ns[i], ns[j]), max(ns[i], ns[j])))
    return np.array(sorted(edges)), np.array(sorted(diag)).reshape(-1, 2), np.array(sorted(bend)).reshape(-1, 2)


def settle(x, pattern, faces, body_p, body_n, body_arm, arm, thick, pin=None, pin_to=None, seconds=2.5, gravity=9.8,
           bend=3e-4, shear=2e-5, mu=0.6, substeps=8, damp=0.985,
           cling=None, slack=None):
    """Drops garment `x` (start place) whose cloth pieces have the lengths of `pattern` onto the body surface points
    body_p / body_n. Trunk cloth (`arm` weight < 0.4) only feels the trunk and sleeves (> 0.55) only the arm (`body_arm` per
    surface point), so cloth at the armpit isn't dragged along by the wrong one. `thick` = air gap per vertex, `pin` 0..1 = how firmly a vertex is held at pin_to, `cling`
    0..1 = how strongly it is drawn onto the body, `slack` = vertices whose cloth may bunch up freely (no push apart)."""
    x = x.copy()
    e, d, b = constraints(faces)
    ij = np.vstack([e, d, b]).astype(np.int64)
    rest = np.linalg.norm(pattern[ij[:, 0]] - pattern[ij[:, 1]], axis=1)
    comp = np.concatenate([np.full(len(e), 1e-7), np.full(len(d), shear), np.full(len(b), bend)])
    long_ = np.zeros(len(ij), bool) if slack is None else slack[ij].all(1)
    cling = np.zeros(len(x)) if cling is None else cling
    rng = np.random.default_rng(7)  # shuffled order: no drift along the mesh's numbering
    o = rng.permutation(len(ij))
    ij, rest, comp, long_ = ij[o], rest[o], comp[o], long_[o]
    n = len(x)
    w = np.ones(n)
    v = np.zeros_like(x)
    groups = []
    for who, of in ((arm < 0.4, body_arm < 0.5), (arm > 0.55, body_arm > 0.3), ((arm >= 0.4) & (arm <= 0.55), body_arm > -1)):
        if who.any():
            groups.append((np.nonzero(who)[0], np.nonzero(of)[0], cKDTree(body_p[of])))
    dd, near = np.empty((n, 3)), np.empty((n, 3), np.int64)
    dt = 1.0 / 60 / substeps
    for frame in range(int(seconds * 60)):
        for who, of, tree in groups:
            dd[who], k = tree.query(x[who], k=3)
            near[who] = of[k]
        dw = 1.0 / (dd + 0.002)
        dw /= dw.max(1, keepdims=True)
        dw = dw / np.maximum(dw.sum(1, keepdims=True), 1.0)
        for _ in range(substeps):
            prev = x.copy()
            v[:, 1] -= gravity * dt
            x += v * dt
            _solve(x, w, ij, rest, comp, dt * dt, long_)
            for _k in range(2):
                _collide(x, prev, w, near, body_p, body_n, dw, thick, mu, cling)
            if pin is not None:
                x += (pin_to - x) * pin[:, None]
            v = (x - prev) / dt * damp
            sp = np.linalg.norm(v, axis=1, keepdims=True)
            v *= np.minimum(1.0, 1.0 / np.maximum(sp, 1e-9))
    return x
