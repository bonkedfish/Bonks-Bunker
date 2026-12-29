# bike_kit.py (D-223) - the small modelling kit the motorcycles are made with: tubes, lathes, extruded plates with chamfers, lofts, thin sheets, boxes.
# Every shape is a closed solid (P points n x 3, F triangles m x 3, UV n x 2); Q (0..1) = how finely round things are cut (near / mid / far models).
# Frame: metres, x right, y up, front -z. Depends on: numpy, mathutils (comes with Blender's bpy) for cutting outlines into triangles.
import math
import numpy as np
import bpy  # noqa: F401  (brings mathutils)
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

Q = 1.0
V = lambda *a: np.array(a, float)
X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)


def seg(n, least=3):
    return max(least, int(round(n * Q)))


def unit(v):
    v = np.asarray(v, float)
    l = np.linalg.norm(v)
    return v / l if l > 1e-12 else v


def frame_of(axis, hint=None):
    a = unit(axis)
    h = V(0, 1, 0) if hint is None else unit(hint)
    if abs(a @ h) > 0.98:
        h = V(1, 0, 0) if abs(a[0]) < 0.9 else V(0, 0, 1)
    u = unit(np.cross(h, a))
    return u, np.cross(a, u), a


def grid(rows, closed_u=True, closed_v=False, caps=True, uv=None):
    """rows: k x n x 3 rings. Skin over them, with flat end caps."""
    R = np.asarray(rows, float)
    k, n = R.shape[:2]
    P = [R.reshape(-1, 3)]
    if uv is None:
        uv = np.stack(np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, k)), -1)
    T = [np.asarray(uv, float).reshape(-1, 2)]
    F = []
    for i in range(k if closed_v else k - 1):
        a, b = i * n, ((i + 1) % k) * n
        m = n if closed_u else n - 1
        j = np.arange(m)
        j2 = (j + 1) % n
        F.append(np.stack([a + j, b + j, b + j2], 1))
        F.append(np.stack([a + j, b + j2, a + j2], 1))
    if caps and not closed_v and closed_u:
        base = k * n
        for row, flip in ((0, False), (k - 1, True)):
            c = R[row].mean(0)
            if np.abs(R[row] - c).max() < 1e-7:
                continue
            P.append(np.vstack([R[row], c[None]]))
            T.append(np.zeros((n + 1, 2)))
            j = np.arange(n)
            t = np.stack([base + j, base + (j + 1) % n, np.full(n, base + n)], 1)
            F.append(t[:, ::-1] if flip else t)
            base += n + 1
    return fix((np.vstack(P), np.vstack(F), np.vstack(T)))


def fix(m):
    """Turns the triangles outward (positive volume)."""
    P, F, T = m
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    F = F[area > 1e-12]
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    o = P.mean(0)
    if np.einsum('ij,ij->i', np.cross(a - o, b - o), c - o).sum() < 0:
        F = F[:, ::-1]
    return P, F, T


def curve(pts, n):
    """Catmull-Rom through the points, n samples evenly by length. Extra columns (radii ...) are carried along."""
    p = np.asarray(pts, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, max(n, 2))[:, None]
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, 13)[:-1 if i < len(q) - 3 else None, None]
        a, b, c, d = q[i - 1:i + 3]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    o = np.vstack(out)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(o[:, :3], axis=0), axis=1))]
    want = np.linspace(0, s[-1], max(n, 2))
    return np.stack([np.interp(want, s, o[:, i]) for i in range(o.shape[1])], 1)


def bent(pts, r, n=5):
    """A straight-sided path with rounded corners of radius r (bent steel tube)."""
    p = np.asarray(pts, float)
    out = [p[0]]
    n = seg(n, 1)
    for i in range(1, len(p) - 1):
        a, b, c = p[i - 1], p[i], p[i + 1]
        u, v = unit(a - b), unit(c - b)
        d = min(r, 0.45 * np.linalg.norm(a - b), 0.45 * np.linalg.norm(c - b))
        s, e = b + u * d, b + v * d
        for t in np.linspace(0, 1, n + 1):
            out.append((1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e)
    out.append(p[-1])
    return np.array(out)


def tube(path, r, sides=12, caps=True, squash=1.0, up=None, closed=False):
    """Round (or squashed) tube along a path; r = one radius or one per point."""
    p = np.asarray(path, float)
    n = seg(sides, 3)
    rr = np.full(len(p), float(r)) if np.isscalar(r) else np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(r)), r)
    tan = np.gradient(p, axis=0) if not closed else np.roll(p, -1, 0) - np.roll(p, 1, 0)
    u, v, _ = frame_of(tan[0], up)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    rings, s = [], 0.0
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    for i in range(len(p)):
        t = unit(tan[i])
        u = unit(u - t * (u @ t))
        v = np.cross(t, u)
        rings.append(p[i] + rr[i] * (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v * squash))
    uv = np.stack(np.meshgrid(a / (2 * np.pi), L), -1)[..., ::-1]
    return grid(rings, True, closed, caps, uv)


def lathe(profile, center, axis, segs=24, hint=None, arc=None):
    """profile: list of (along the axis, radius). Closed solid when it starts and ends at radius 0, or as a ring when it returns to its start."""
    u, v, a = frame_of(axis, hint)
    pr = np.asarray(profile, float)
    ring = np.allclose(pr[0], pr[-1]) and len(pr) > 3
    if ring:
        pr = pr[:-1]
    n = seg(segs, 5)
    t = np.linspace(0, 2 * np.pi, n + 1)
    c = np.asarray(center, float)
    rows = c + pr[:, None, 0:1] * a + pr[:, None, 1:2] * (np.cos(t)[None, :, None] * u + np.sin(t)[None, :, None] * v)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))]
    uv = np.stack(np.meshgrid(t / (2 * np.pi), L), -1)
    if ring:
        rows = np.concatenate([rows, rows[:1]])
        uv = np.concatenate([uv, uv[-1:] + [0, 0.001]])
    P = rows.reshape(-1, 3)
    k, m = rows.shape[:2]
    F = []
    for i in range(k - 1):
        j = np.arange(m - 1)
        A, B = i * m, (i + 1) * m
        F += [np.stack([A + j, B + j, B + j + 1], 1), np.stack([A + j, B + j + 1, A + j + 1], 1)]
    return fix((P, np.vstack(F), uv.reshape(-1, 2)))


def cyl(a, b, r, sides=16, r2=None, bevel=0.0):
    a, b = np.asarray(a, float), np.asarray(b, float)
    L = np.linalg.norm(b - a)
    r2 = r if r2 is None else r2
    e = min(bevel, L * 0.45)
    pr = [(0, 0), (0, r - e), (e, r), (L - e, r2), (L, r2 - e), (L, 0)] if e > 0 and Q > 0.5 else [(0, 0), (0, r), (L, r2), (L, 0)]
    return lathe(pr, a, b - a, sides)


def outline(pts, r=0.0, n=4):
    """Closed 2D outline with rounded corners. pts may carry their own radius as a third number."""
    out = []
    n = seg(n, 1)
    k = len(pts)
    for i in range(k):
        b = np.array(pts[i][:2], float)
        rad = pts[i][2] if len(pts[i]) > 2 else r
        a, c = np.array(pts[i - 1][:2], float), np.array(pts[(i + 1) % k][:2], float)
        if rad <= 0:
            out.append(b)
            continue
        u, v = unit(a - b), unit(c - b)
        d = min(rad, 0.48 * np.linalg.norm(a - b), 0.48 * np.linalg.norm(c - b))
        for t in np.linspace(0, 1, n + 1):
            out.append((1 - t) ** 2 * (b + u * d) + 2 * t * (1 - t) * b + t * t * (b + v * d))
    o = np.array(out)
    x, y = o[:, 0], o[:, 1]
    return o if (x * np.roll(y, -1) - np.roll(x, -1) * y).sum() > 0 else o[::-1]


def circle(c, r, n=16, start=0.0):
    a = np.linspace(0, 2 * np.pi, seg(n, 5), endpoint=False) + start
    return np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a)], 1)


def inset(o, d):
    e = np.roll(o, -1, 0) - o
    e = e / np.maximum(np.linalg.norm(e, axis=1), 1e-9)[:, None]
    nrm = np.stack([-e[:, 1], e[:, 0]], 1)
    m = nrm + np.roll(nrm, 1, 0)
    l = np.maximum((m * nrm).sum(1), 0.45)[:, None]
    return o + m / l * d


def plate(o, h, at, axis, up=None, bevel=0.0, holes=(), both=True, back=0.0):
    """Outline o (2D, counter-clockwise) pushed out h along axis from `at`. up = where the outline's second number points. holes = outlines cut out."""
    a = unit(axis)
    v = V(0, 1, 0) if up is None else unit(up)
    v = unit(v - a * (v @ a))
    u = np.cross(v, a)
    at = np.asarray(at, float)
    put = lambda q, s: at + q[:, :1] * u + q[:, 1:2] * v + a * s
    n = len(o)
    if bevel > 0 and Q > 0.5:
        i = inset(o, bevel)
        rings = [(o, 0.0)] if not both else [(i, 0.0), (o, bevel)]
        rings += [(o, h - bevel), (i, h)]
    else:
        rings = [(o, 0.0), (o, h)]
    P, T, F, base = [], [], [], 0
    for q, s in rings:
        P.append(put(q, s))
        T.append(q)
    for k in range(len(rings) - 1):
        j = np.arange(n)
        j2 = (j + 1) % n
        A, B = k * n, (k + 1) * n
        F += [np.stack([A + j, A + j2, B + j2], 1), np.stack([A + j, B + j2, B + j], 1)]
    base = len(rings) * n
    hs = [np.asarray(x) for x in holes] if Q > 0.5 else []
    for q, s, top in ((rings[0][0], 0.0, False), (rings[-1][0], h, True)):
        pts, tri = fill(q, hs)
        P.append(put(pts, s))
        T.append(pts)
        F.append((tri if top else tri[:, ::-1]) + base)
        base += len(pts)
    for hh in hs:
        m = len(hh)
        P += [put(hh, 0.0), put(hh, h)]
        T += [hh, hh]
        j = np.arange(m)
        j2 = (j + 1) % m
        F += [np.stack([base + j, base + m + j2, base + j2], 1), np.stack([base + j, base + m + j, base + m + j2], 1)]
        base += 2 * m
    P, F, T = np.vstack(P), np.vstack(F), np.vstack(T)
    vol = np.einsum('ij,ij->i', np.cross(P[F[:, 0]], P[F[:, 1]]), P[F[:, 2]]).sum()
    return P, (F if vol > 0 else F[:, ::-1]), T


def fill(q, holes):
    vs = [Vector(p) for p in q]
    faces = [list(range(len(q)))]
    for h in holes:
        faces.append(list(range(len(vs), len(vs) + len(h)))[::-1])
        vs += [Vector(p) for p in h]
    out = delaunay_2d_cdt(vs, [], faces, 2 if not holes else 3, 1e-9)
    p = np.array([list(v) for v in out[0]])
    tri = np.array([list(f) for f in out[2]], int)
    a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]
    flip = ((b - a)[:, 0] * (c - a)[:, 1] - (b - a)[:, 1] * (c - a)[:, 0]) < 0
    tri[flip] = tri[flip][:, ::-1]
    return p, tri


def box(c, size, r=0.0, rot=None, bevel=None):
    """Box with rounded upright edges and chamfered top and bottom. rot = 3 x 3 (columns: its x, y, z)."""
    w, h, d = size
    b = min(r, 0.006) if bevel is None else bevel
    o = outline([(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)], r, 3)
    P, F, T = plate(o, h, V(0, -h / 2, 0), Y, -Z, b)
    if rot is not None:
        P = P @ np.asarray(rot).T
    return P + np.asarray(c, float), F, T


def rot(axis, deg):
    a = unit(axis)
    t = math.radians(deg)
    K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K


def turn(m, axis, deg, about=(0, 0, 0)):
    o = np.asarray(about, float)
    return (m[0] - o) @ rot(axis, deg).T + o, m[1], m[2]


def move(m, d):
    return m[0] + np.asarray(d, float), m[1], m[2]


def mirror(m):
    return m[0] * [-1, 1, 1], m[1][:, ::-1], m[2]


def join(ms):
    P, F, T, b = [], [], [], 0
    for m in ms:
        P.append(m[0]); F.append(m[1] + b); T.append(m[2]); b += len(m[0])
    return np.vstack(P), np.vstack(F), np.vstack(T)


def sheet(g, thick, uv=None, rim=True):
    """A thin panel: g = rows x cols x 3 points of its outer side; thick goes to the inside (away from the normal)."""
    G = np.asarray(g, float)
    k, n = G.shape[:2]
    du = np.gradient(G, axis=1)
    dv = np.gradient(G, axis=0)
    N = np.cross(du, dv)
    N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[..., None]
    I = G - N * thick
    if uv is None:
        uv = np.stack(np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, k)), -1)
    uv = np.asarray(uv, float)
    P = np.vstack([G.reshape(-1, 3), I.reshape(-1, 3)])
    T = np.vstack([uv.reshape(-1, 2), np.full((k * n, 2), -9.0)])
    idx = np.arange(k * n).reshape(k, n)
    a, b, c, d = idx[:-1, :-1].ravel(), idx[:-1, 1:].ravel(), idx[1:, 1:].ravel(), idx[1:, :-1].ravel()
    top = np.vstack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
    F = [top, top[:, ::-1] + k * n]
    loop = np.r_[idx[0, :], idx[1:, -1], idx[-1, -2::-1], idx[-2:0:-1, 0]]
    base = 2 * k * n
    m = len(loop)
    P = np.vstack([P, P[loop], P[loop + k * n]])
    T = np.vstack([T, np.full((2 * m, 2), -9.0)])
    j = np.arange(m)
    j2 = (j + 1) % m
    F += [np.stack([base + j, base + m + j2, base + j2], 1), np.stack([base + j, base + m + j, base + m + j2], 1)]
    return P, np.vstack(F), T


def sheet_z(g, thick, uv=None):
    """sheet() for either winding: the panel's outer side is the side it was given bulging to (checked by the caller with `out`)."""
    return sheet(g, thick, uv)


def fender(c, r, a0, a1, w, side=0.35, thick=0.003, n=22, m=9, flare=0.0, tail=1.0, lip=True):
    """Mudguard: arc round the axle c (degrees, 0 = up, + = back), w wide, its sides coming down `side` of the half width."""
    n, m = seg(n, 5), seg(m, 3) | 1
    g = []
    for i, a in enumerate(np.radians(np.linspace(a0, a1, n))):
        d = V(0, math.cos(a), math.sin(a))
        f = i / (n - 1)
        ww = w * (1.0 - (1.0 - tail) * max(0.0, abs(f - 0.5) * 2 - 0.6) / 0.4)
        row = []
        for s in np.linspace(-1, 1, m):
            t = s * math.pi / 2
            x = math.copysign(abs(math.sin(t)) ** 0.75, s) * ww / 2
            drop = (1 - math.cos(t) ** 0.6 if abs(s) < 1 else 1.0) * side * w
            row.append(c + d * (r - drop + flare * abs(f - 0.5) * 2 * 0.02) + V(x, 0, 0))
        g.append(row)
    g = np.array(g)
    uv = np.stack(np.meshgrid(np.linspace(-1, 1, m), np.linspace(0, 1, n)), -1)
    return outward(sheet, g, thick, uv, c)


def outward(fn, g, thick, uv, inside):
    """Makes the sheet so that its outer side looks away from the point `inside`."""
    G = np.asarray(g, float)
    k, n = G.shape[:2]
    N = np.cross(G[k // 2, min(n // 2 + 1, n - 1)] - G[k // 2, n // 2 - 1], G[min(k // 2 + 1, k - 1), n // 2] - G[k // 2 - 1, n // 2])
    if N @ (G[k // 2, n // 2] - np.asarray(inside, float)) < 0:
        G = G[:, ::-1]
        uv = None if uv is None else np.asarray(uv)[:, ::-1]
    return fn(G, thick, uv)


def ring_section(w, top, bot, e_top=2.4, e_bot=2.4, n=28, pinch=0.0):
    """Tank / seat cross-section: half width w, heights above / below the widest line, roundness exponents (2 = ellipse, more = boxier)."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + np.pi / 2
    c, s = np.cos(a), np.sin(a)
    e = np.where(s >= 0, e_top, e_bot)
    x = np.sign(c) * np.abs(c) ** (2 / e) * w
    y = np.where(s >= 0, np.abs(s) ** (2 / e_top) * top, -np.abs(s) ** (2 / e_bot) * bot)
    if pinch:
        x = x * (1 - pinch * np.clip(-y / max(bot, 1e-6), 0, 1) ** 1.5)
    return np.stack([x, y], 1)


def loft(st, n_along=24, n_round=28, round_ends=(0.0, 0.0), axis='z'):
    """st: stations [z, y of the widest line, half width, top, bottom, e_top, e_bot, pinch] along the bike. Smooth between them. round_ends = m by which the
    ends are rounded off. UV = (metres along, 0 at the bottom middle .. 0.5 at the top .. 1)."""
    s = np.asarray(st, float)
    t = np.linspace(0, 1, seg(n_along, 4))
    key = np.linspace(0, 1, len(s)) if len(s) > 2 else np.array([0, 1.0])
    key = np.r_[0, np.cumsum(np.abs(np.diff(s[:, 0])) + 1e-6)]
    key /= key[-1]
    q = np.stack([_smooth(key, s[:, i], t) for i in range(s.shape[1])], 1)
    ends = []
    rows, uv = [], []
    n = seg(n_round, 8)
    n += n % 2
    L = abs(s[-1, 0] - s[0, 0])
    qs = [(r, 1.0) for r in q]
    if Q > 0.3:
        for (which, amt) in ((0, round_ends[0]), (-1, round_ends[1])):
            if amt > 0:
                r = q[which].copy()
                sg = math.copysign(1, s[which, 0] - s[-1 - which if which == 0 else 0, 0])
                extra = []
                k = 3 if Q > 0.7 else 1
                for i in range(1, k + 1):
                    th = i / k * math.pi / 2 * 0.98
                    e = r.copy()
                    e[0] += sg * amt * math.sin(th)
                    f = math.cos(th)
                    shrink = 1 - min(1.0, amt / max(r[2], 0.01)) * (1 - f)
                    extra.append((e, max(shrink, 0.02)))
                qs = extra[::-1] + qs if which == 0 else qs + extra
    for r, k in qs:
        o = ring_section(r[2] * k, r[3] * k, r[4] * k, max(r[5], 1.2), max(r[6], 1.2), n, r[7] if len(r) > 7 else 0.0)
        rows.append(np.stack([o[:, 0], o[:, 1] + r[1], np.full(n, r[0])], 1))
    R = np.array(rows)
    u = np.linspace(0, 1, n, endpoint=False)
    U = np.stack([R[..., 2] - R[0, 0, 2], np.broadcast_to(u, R.shape[:2])], -1)
    return grid(R, True, False, True, U)


def _smooth(x, y, t):
    """Monotone cubic (no overshoot) through (x, y) at t."""
    h = np.diff(x)
    d = np.diff(y) / h
    m = np.zeros(len(x))
    m[1:-1] = np.where(d[:-1] * d[1:] > 0, 2 * d[:-1] * d[1:] / np.where(d[:-1] + d[1:] == 0, 1, d[:-1] + d[1:]), 0)
    m[0], m[-1] = d[0], d[-1]
    i = np.clip(np.searchsorted(x, t) - 1, 0, len(x) - 2)
    u = (t - x[i]) / h[i]
    return ((2 * u ** 3 - 3 * u ** 2 + 1) * y[i] + (u ** 3 - 2 * u ** 2 + u) * h[i] * m[i] + (-2 * u ** 3 + 3 * u ** 2) * y[i + 1] + (u ** 3 - u ** 2) * h[i] * m[i + 1])


def smooth_rows(stations, n):
    """Interpolates whole rows of numbers (first number = the running one) with the monotone cubic."""
    s = np.asarray(stations, float)
    k = np.r_[0, np.cumsum(np.abs(np.diff(s[:, 0])) + 1e-6)]
    t = np.linspace(0, k[-1], n)
    return np.stack([_smooth(k, s[:, i], t) for i in range(s.shape[1])], 1)
