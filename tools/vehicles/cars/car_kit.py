# car_kit.py (D-225) - what car bodies are made of: smooth curves, "charts" (a body surface as a function of two numbers), panels cut out of a chart as 2D outlines
# (doors, window openings, wheel arches: shapely does the cutting) and rounded strips where two surfaces meet.
# A mesh here = (points, triangles, uv, normals); normals come from the surface itself, so shading is smooth however the panel is cut.
# Frame: metres, x = left (driver), y = up, +z = front of the car. s = metres behind the front bumper. Depends on: numpy, shapely, ../bike_kit.py.
import os, sys
import numpy as np
import shapely
import shapely.affinity
from shapely.geometry import Polygon, LineString, Point, MultiPolygon, box as sbox
from shapely.ops import unary_union
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import bike_kit as K
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

V = K.V


def crv(keys):
    """Smooth curve through (x, y) keys without overshoot, flat outside. A number = constant."""
    if callable(keys):
        return keys
    if np.isscalar(keys):
        return lambda x: np.full(np.shape(x), float(keys))
    k = np.asarray(keys, float)
    if len(k) == 2:
        return lambda x: np.interp(np.asarray(x, float), k[:, 0], k[:, 1])
    grid = np.linspace(k[0, 0], k[-1, 0], 600)
    val = K._smooth(k[:, 0], k[:, 1], grid)
    return lambda x: np.interp(np.asarray(x, float), grid, val)


def lin(keys):
    k = np.asarray(keys, float)
    return lambda x: np.interp(np.asarray(x, float), k[:, 0], k[:, 1])


class Chart:
    """fn(u, v) -> points; out = direction the outer side roughly looks at."""

    def __init__(self, fn, out, rows=(), scale=(1.0, 1.0)):
        self.fn, self.out, self.rows, self.scale = fn, np.asarray(out, float), rows, scale

    def at(self, q, off=0.0):
        q = np.asarray(q, float).reshape(-1, 2)
        P = self.fn(q[:, 0], q[:, 1])
        return P + self.normal(q) * off if off else P

    def normal(self, q, h=0.004):
        q = np.asarray(q, float).reshape(-1, 2)
        u, v = q[:, 0], q[:, 1]
        a = self.fn(u + h, v) - self.fn(u - h, v)
        b = self.fn(u, v + h) - self.fn(u, v - h)
        n = np.cross(a, b)
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
        return np.where((n @ self.out)[:, None] < 0, -n, n)


def polys(g):
    if g is None or g.is_empty:
        return []
    if g.geom_type == "Polygon":
        return [g]
    return [p for p in getattr(g, "geoms", []) if p.geom_type == "Polygon" and p.area > 1e-5]


def ring_pts(ring, step):
    c = np.asarray(ring.coords)[:-1]
    out = []
    n = len(c)
    for i in range(n):
        a, b = c[i], c[(i + 1) % n]
        k = max(1, int(np.ceil(np.linalg.norm(b - a) / step - 0.2)))
        out.append(a + (b - a) * np.arange(k)[:, None] / k)
    return np.vstack(out)


def thin(ring, tol, step):
    """Ring with points only where it bends (tol) and at least every `step`."""
    r = shapely.simplify(Polygon(ring), tol)
    if r.is_empty or r.geom_type != "Polygon" or len(r.exterior.coords) < 4:
        r = Polygon(ring)
    return ring_pts(r.exterior, step)


def orient(P, F, N):
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    d = (np.cross(b - a, c - a) * N[F].mean(1)).sum(1)
    F = F.copy()
    F[d < 0] = F[d < 0][:, ::-1]
    return F


def panel(poly, ch, step=0.14, off=0.0, flange=0.0, tol=0.0012, inside=False, flange_only=False, edge_step=None, rows=None):
    """Skin over a 2D outline (with holes) on chart ch. flange = the edge is turned in by so many metres. inside = the skin looks the other way (lining)."""
    out = []
    for p in polys(poly):
        rings = [thin(np.asarray(r.coords), tol, edge_step or step) for r in [p.exterior] + list(p.interiors)]
        rings = [r for r in rings if len(r) >= 3]
        if not flange_only:
            sc = np.array(ch.scale) / step
            vs, edges, n = [], [], 0
            for r in rings:
                vs.append(r)
                j = np.arange(len(r))
                edges += [(int(n + a), int(n + (a + 1) % len(r))) for a in j]
                n += len(r)
            lo_u, lo_v, hi_u, hi_v = p.bounds
            us = np.arange(np.floor(lo_u * sc[0]) + 0.5, np.ceil(hi_u * sc[0])) / sc[0]
            pts = []
            rr = ch.rows if rows is None else rows
            if rows is not None and len(rows) == 0:
                pass  # outline only
            elif len(rr):
                for f in rr:
                    pts.append(np.stack([us, np.broadcast_to(f(us), us.shape)], 1))
            else:
                vv = np.arange(np.floor(lo_v * sc[1]) + 0.5, np.ceil(hi_v * sc[1])) / sc[1]
                g = np.stack(np.meshgrid(us, vv), -1).reshape(-1, 2)
                pts.append(g)
            g = np.vstack(pts) if pts else np.zeros((0, 2))
            q = Polygon(rings[0], rings[1:])
            if not q.is_valid:
                q = q.buffer(0)
            room = q.buffer(-min(0.022, step * 0.22))
            if len(g) and not room.is_empty:
                g = g[shapely.contains_xy(room, g[:, 0], g[:, 1])]
                vs.append(g)
            A = np.vstack(vs)
            r = delaunay_2d_cdt([Vector(x) for x in A * sc], edges, [], 0, 1e-7)
            U = np.array([list(x) for x in r[0]]) / sc
            F = np.array([list(f) for f in r[2]], int)
            c = U[F].mean(1)
            F = F[shapely.contains_xy(q, c[:, 0], c[:, 1])]
            if len(F):
                P, N = ch.at(U, off), ch.normal(U)
                if inside:
                    N = -N
                out.append((P, orient(P, F, N), U, N))
        if flange:
            for k, r in enumerate(rings):
                P, N = ch.at(r, off), ch.normal(r)
                sg = 1 if inside else -1
                I = P + sg * N * flange
                m = len(r)
                j = np.arange(m)
                j2 = (j + 1) % m
                F = np.vstack([np.stack([j, j2, m + j2], 1), np.stack([j, m + j2, m + j], 1)])
                # the wall looks away from the skin's middle: outward for the outline, into the hole for holes
                e = np.roll(P, -1, 0) - np.roll(P, 1, 0)
                w = np.cross(e, N)
                w /= np.maximum(np.linalg.norm(w, axis=1), 1e-9)[:, None]
                c = Polygon(r)
                sh = 0.004
                probe = ch.at(r + 0.0) + w * sh
                # inside / outside told in the chart
                area = Polygon(r).exterior.is_ccw
                du = np.roll(r, -1, 0) - np.roll(r, 1, 0)
                side = np.stack([du[:, 1], -du[:, 0]], 1) * (1 if area else -1)  # outward in the chart
                side /= np.maximum(np.linalg.norm(side, axis=1), 1e-9)[:, None]
                wo = ch.fn(r[:, 0] + side[:, 0] * sh, r[:, 1] + side[:, 1] * sh) - ch.fn(r[:, 0], r[:, 1])
                if k > 0:
                    wo = -wo
                w = np.where(((w * wo).sum(1) < 0)[:, None], -w, w)
                PP, NN = np.vstack([P, I]), np.vstack([w, w])
                out.append((PP, orient(PP, F, NN), np.zeros((2 * m, 2)), None))
    return join(out)


def join(ms):
    ms = [m for m in ms if m is not None and len(m[1])]
    if not ms:
        return None
    P, F, T, N, b = [], [], [], [], 0
    for m in ms:
        P.append(m[0]); F.append(m[1] + b); T.append(m[2])
        N.append(m[3] if len(m) > 3 and m[3] is not None else np.full((len(m[0]), 3), np.nan))
        b += len(m[0])
    return np.vstack(P), np.vstack(F), np.vstack(T), np.vstack(N)


def strip(rows, normals=None, out=None):
    """Skin between point rows (k x n x 3) with given normals per row point; out = rough outer direction if there are no normals."""
    R = np.asarray(rows, float)
    k, n = R.shape[:2]
    idx = np.arange(k * n).reshape(k, n)
    a, b, c, d = idx[:-1, :-1].ravel(), idx[:-1, 1:].ravel(), idx[1:, 1:].ravel(), idx[1:, :-1].ravel()
    F = np.vstack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
    P = R.reshape(-1, 3)
    e = np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1)
    F = F[e > 1e-10]
    T = np.stack(np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, k)), -1).reshape(-1, 2)
    if normals is None:
        fn = np.broadcast_to(np.asarray(out, float), P.shape) if np.ndim(out) == 1 else np.asarray(out).reshape(-1, 3)
        return P, orient(P, F, fn), T, None
    N = np.asarray(normals, float).reshape(-1, 3)
    return P, orient(P, F, N), T, N


def fillet(A, Na, C, B, Nb, segs=3):
    """Rounded edge: from the points A (normals Na) round the corner line C to the points B (normals Nb)."""
    rows, nr = [], []
    for t in np.linspace(0, 1, segs + 1):
        rows.append((1 - t) ** 2 * A + 2 * t * (1 - t) * C + t * t * B)
        n = Na * (1 - t) + Nb * t
        nr.append(n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None])
    return strip(rows, nr)


def sweep(path, prof, up=(0, 1, 0), caps=True, closed=False, smooth=True):
    """Pushes a 2D outline (closed; first number = to the outside of the path, second = up) along a 3D path. Good for bumpers, mouldings, seals."""
    p = np.asarray(path, float)
    o = np.asarray(prof, float)
    up = np.asarray(up, float)
    t = np.gradient(p, axis=0) if not closed else np.roll(p, -1, 0) - np.roll(p, 1, 0)
    rows = []
    for i in range(len(p)):
        d = K.unit(t[i])
        side = K.unit(np.cross(d, up))
        u = np.cross(side, d)
        oo = o[i] if o.ndim == 3 else o
        rows.append(p[i] + oo[:, :1] * side + oo[:, 1:2] * u)
    m = K.grid(rows, True, closed, caps)
    return m


def offset2(c, d):
    """Points of an open 2D line moved to its left by d (one number or one per point)."""
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1), 1e-9)[:, None]
    d = np.broadcast_to(np.asarray(d, float), (len(c),))
    return c + np.stack([-t[:, 1], t[:, 0]], 1) * d[:, None]


def rounded(poly, r):
    """Outline with its corners rounded by r (both ways)."""
    g = poly.buffer(-r, quad_segs=4).buffer(2 * r, quad_segs=4).buffer(-r, quad_segs=4)
    return g


def rect(u0, u1, v0, v1, r=0.0):
    b = sbox(min(u0, u1), min(v0, v1), max(u0, u1), max(v0, v1))
    return b.buffer(-r).buffer(r, quad_segs=4) if r > 0 else b


def with_normals(m):
    return (m[0], m[1], m[2], m[3] if len(m) > 3 else None)


def mirror(m):
    f = np.array([-1.0, 1, 1])
    return m[0] * f, m[1][:, ::-1], m[2], (None if len(m) < 4 or m[3] is None else m[3] * f)


def turned(m, axis, deg, about):
    R = K.rot(axis, deg)
    o = np.asarray(about, float)
    n = None if len(m) < 4 or m[3] is None else m[3] @ R.T
    return (m[0] - o) @ R.T + o, m[1], m[2], n
