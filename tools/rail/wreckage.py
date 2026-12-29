# wreckage.py (D-227) - what lies round the wrecked trains: a car door as a ramp, crates of Lot 7, heaps of grain and coal, rails torn up and bent, earth ploughed up, barricades of the camps.
# y = 0 is the ground, only the ramp hangs on a car (y from the rail top). Depends on: rail_model.py.
from rail_model import *


def ramp(level):
    """A boxcar's sliding door laid from the ground up to the floor of a car: from x = 1.44, y = 1.12 down to x = 5.0, y = -0.62."""
    m = Model(level)
    a, b = V(1.44, 1.09, 0), V(5.05, -0.62, 0)
    d = K.unit(b - a)
    up = V(-d[1], d[0], 0)
    L = np.linalg.norm(b - a)
    P = ribs(L, 0.36, 0.10, 0.22, 0.032) if level > 0 else [(0, 0), (L, 0)]
    m.add(profile_sheet(P, (a - Z * 1.0, d, up), V(0, 0, 2.0), 2 if level == 2 else 1), "paint", uv2=(0.3, 1.0), small=False, cull=False)
    q = quad(a - Z, a + Z, b + Z, b - Z)
    n = np.cross(q[0][q[1][0][1]] - q[0][q[1][0][0]], q[0][q[1][0][2]] - q[0][q[1][0][0]])
    m.add((q[0] - up * 0.03, q[1] if n[1] < 0 else q[1][:, ::-1], q[2]), "paint", uv2=(0.3, 1.0), small=False, cull=False)
    for z in (-1.0, 1.0):
        c = (a + b) / 2 + Z * z
        M = box(V(0, 0, 0), (L, 0.07, 0.07))
        R = np.column_stack([d, up, Z])
        m.add((M[0] @ R.T + c, M[1], M[2]), "paint", uv2=(0.3, 1.0), small=False)
    for i, z in enumerate((-0.45, 0.1, 0.62)):  # boards against slipping
        M = box(V(0, 0.05, z), (L * (0.94 - 0.03 * i), 0.035, 0.24), 0.006)
        R = np.column_stack([d, up, Z])
        P2 = M[0] @ R.T + (a + b) / 2
        m.add((P2, M[1], np.column_stack([M[0][:, 0], M[0][:, 2]])), "timber", small=False)
    return m


def crate(level, stencil="lot7"):
    """Plywood crate 1.2 x 0.9 x 0.8 with battens, on two skids."""
    m = Model(level)
    w, h, d = 1.2, 0.86, 0.82
    for s in (-1, 1):
        P, F, T = box(V(0, 0.045, s * 0.30), (w, 0.09, 0.09))
        m.add((P, F, np.column_stack([P[:, 0], P[:, 1]])), "timber", small=False)
    for ax, wd in ((V(0, 0, 1), w), (V(0, 0, -1), w), (V(1, 0, 0), d), (V(-1, 0, 0), d)):
        r = np.cross(Y, ax)
        c = V(0, 0.09 + h / 2, 0) + ax * (d / 2 if abs(ax[2]) > 0.5 else w / 2)
        p = [c - r * wd / 2 - Y * h / 2, c + r * wd / 2 - Y * h / 2, c + r * wd / 2 + Y * h / 2, c - r * wd / 2 + Y * h / 2]
        m.add(quad(*p), "plank", uv2=(0.3 + 0.2 * ax[0], 1.0), small=False, cull=False)
        if level > 0:
            for y in (-h / 2 + 0.05, h / 2 - 0.05):
                M = box(V(0, 0, 0), (wd + 0.03, 0.10, 0.025))
                R = np.column_stack([r, Y, ax])
                m.add((M[0] @ R.T + c + Y * y + ax * 0.012, M[1], np.column_stack([M[0][:, 0], M[0][:, 1]])), "timber", small=False)
            for x in (-wd / 2 + 0.04, wd / 2 - 0.04):
                M = box(V(0, 0, 0), (0.09, h - 0.16, 0.025))
                R = np.column_stack([r, Y, ax])
                m.add((M[0] @ R.T + c + r * x + ax * 0.012, M[1], np.column_stack([M[0][:, 1], M[0][:, 0]])), "timber", small=False)
        decal(m, stencil, c + ax * 0.001 + Y * 0.02, r, Y, w=min(0.86, wd - 0.24), mat="sign")
    m.add(quad(V(-w / 2, 0.09 + h, d / 2), V(w / 2, 0.09 + h, d / 2), V(w / 2, 0.09 + h, -d / 2), V(-w / 2, 0.09 + h, -d / 2)), "plank", uv2=(0.7, 1.0), small=False, cull=False)
    return m


def heap(level, mat, r=2.6, h=1.0, seed=1, stretch=1.0):
    m = Model(level)
    rng = np.random.default_rng(seed)
    n, k = ((34, 13) if level == 2 else ((16, 6) if level == 1 else (9, 3)))
    ph = rng.random(6) * 6.28
    P, F = [[0, h, 0]], []
    for i in range(1, k + 1):
        t = i / k
        for j in range(n):
            a = 2 * np.pi * j / n
            rr = r * t * (1 + 0.13 * math.sin(3 * a + ph[0]) + 0.08 * math.sin(5 * a + ph[1]))
            y = h * (1 - t) ** 1.12 + 0.035 * math.sin(7 * a + 9 * t + ph[2]) * (1 - t) - (0.12 if i == k else 0.0) + (rng.normal() * 0.012 if mat != "earth" else rng.normal() * 0.06 * (1 - t))
            P.append([rr * math.cos(a) * stretch, y, rr * math.sin(a)])
    for j in range(n):
        F.append([0, 1 + (j + 1) % n, 1 + j])
    for i in range(k - 1):
        for j in range(n):
            a, b = 1 + i * n + j, 1 + i * n + (j + 1) % n
            F += [[a, b, b + n], [a, b + n, a + n]]
    P = np.array(P, float)
    m.add((P, np.array(F), P[:, [0, 2]]), mat, small=False, cull=False, angle=75)
    if level == 2 and mat in ("coal", "earth"):
        for i in range(46):
            a, q = rng.random() * 6.28, r * rng.uniform(0.55, 1.25)
            s = rng.uniform(0.04, 0.13)
            R = K.rot(rng.normal(size=3), rng.random() * 360)
            M = box(V(0, 0, 0), (s * 1.3, s, s * 0.9), s * 0.2)
            m.add((M[0] @ R.T + V(q * math.cos(a) * stretch, max(h * (1 - q / r), 0) + s * 0.25, q * math.sin(a)), M[1], M[2]), mat)
    return m


def bent_rails(level, seed=1):
    """Two rails torn out of the track, twisted up, a few ties still hanging on them."""
    m = Model(level)
    rng = np.random.default_rng(seed)
    n = 40 if level == 2 else (14 if level == 1 else 7)
    for g in (-1, 1):
        k = [V(g * 0.75, 0.05, -7.5), V(g * 0.75 + rng.normal() * 0.2, 0.1, -4.5), V(g * 0.8 + rng.uniform(0.3, 1.0), 0.45 + rng.random() * 0.5, -1.2), V(g * 0.6 + rng.uniform(0.8, 2.2), 1.1 + rng.random() * 0.9, 2.2), V(g * 0.3 + rng.uniform(1.8, 4.0), 0.7 + rng.random() * 1.4, 5.2)]
        c = K.curve(k, n)
        sec = [(-0.076, 0), (-0.076, 0.012), (-0.012, 0.04), (-0.010, 0.12), (-0.037, 0.132), (-0.036, 0.165), (0.036, 0.165), (0.037, 0.132), (0.010, 0.12), (0.012, 0.04), (0.076, 0.012), (0.076, 0)]
        rows = []
        T = np.gradient(c, axis=0)
        for i in range(n):
            t = K.unit(T[i])
            roll = 1.3 * max(0, i / n - 0.35) * g
            u = K.unit(np.cross(Y, t))
            v = np.cross(t, u)
            u, v = u * math.cos(roll) + v * math.sin(roll), v * math.cos(roll) - u * math.sin(roll)
            rows.append([c[i] + u * a + v * b for a, b in sec])
        m.add(K.grid(rows, True, False, True), "rail", uv2=(0.0, 0.0), small=False, angle=30)
    if level > 0:
        for i in range(7):
            z = -6.8 + i * 0.9 + rng.normal() * 0.15
            P, F, T = box(V(0, 0, 0), (2.59, 0.18, 0.23), 0.012 if level == 2 else 0.0)
            R = K.rot(Y, rng.uniform(-16, 16)) @ K.rot(Z, rng.uniform(-6, 9)) @ K.rot(X, rng.uniform(-20, 20))
            m.add((P @ R.T + V(rng.normal() * 0.25, 0.02 + 0.03 * i, z), F, np.column_stack([P[:, 0] + i, P[:, 2] * 0.5 + P[:, 1]])), "timber", small=False)
    return m


def loose_ties(level):
    m = Model(level)
    rng = np.random.default_rng(9)
    for i in range(9):
        P, F, T = box(V(0, 0, 0), (2.59 * (1 if i % 4 else 0.5), 0.18, 0.23), 0.012 if level == 2 else 0.0)
        R = K.rot(Y, rng.uniform(0, 180)) @ K.rot(Z, rng.uniform(-14, 14)) @ K.rot(X, rng.uniform(-30, 30))
        m.add((P @ R.T + V(rng.uniform(-3, 3), rng.uniform(0.02, 0.28), rng.uniform(-3, 3)), F, np.column_stack([P[:, 0] + i, P[:, 2] * 0.5 + P[:, 1]])), "timber", small=False)
    return m


def barricade(level):
    """Camp wall of ties, sheet metal and a car panel, 3.6 m long, 1.5 m high."""
    m = Model(level)
    rng = np.random.default_rng(12)
    for x in (-1.65, 0.0, 1.65):
        P, F, T = box(V(x, 0.75, -0.16), (0.23, 1.6, 0.18), 0.012 if level == 2 else 0.0)
        m.add((P, F, np.column_stack([P[:, 1], P[:, 0]])), "timber", small=False)
        P, F, T = box(V(0, 0, 0), (0.18, 1.5, 0.16))
        R = K.rot(X, 38)
        m.add((P @ R.T + V(x, 0.52, -0.62), F, np.column_stack([P[:, 1], P[:, 0]])), "timber", small=False)
    for i in range(3):
        P, F, T = box(V(rng.uniform(-0.12, 0.12), 0.16 + i * 0.27, 0.03), (3.6 + rng.uniform(-0.2, 0.3), 0.23, 0.18), 0.012 if level == 2 else 0.0)
        m.add((P, F, np.column_stack([P[:, 0] + i, P[:, 1]])), "timber", small=False)
    for x, w, a in ((-1.05, 1.35, 3.0), (0.75, 1.75, -4.0)):
        P = ribs(w, 0.19, 0.03, 0.12, 0.028) if level > 0 else [(0, 0), (w, 0)]
        q = profile_sheet(P, (V(-w / 2, 0, 0), X, Z), V(0, 0.95, 0), 1)
        R = K.rot(Z, a)
        for g in (0, 1):
            f = q[1] if g == 0 else q[1][:, ::-1]
            m.add((q[0] @ R.T + V(x, 0.62, 0.135 - 0.006 * g), f, q[2]), "galv", uv2=(0.2 + x * 0.1, 0.0), small=False, cull=False)
    return m


WRECKAGE = {
    "ramp": (ramp, {}), "crate_lot7": (lambda l: crate(l, "lot7"), {"boxes": [[0, 0.48, 0, 1.2, 0.95, 0.82]]}), "crate_plain": (lambda l: crate(l, "fragile"), {"boxes": [[0, 0.48, 0, 1.2, 0.95, 0.82]]}),
    "grain_heap": (lambda l: heap(l, "grain", 2.8, 0.95, 1), {"heap": [2.8, 0.95, 1.0]}), "grain_bank": (lambda l: heap(l, "grain", 2.0, 0.75, 4, 2.4), {"heap": [2.0, 0.75, 2.4]}), "coal_heap": (lambda l: heap(l, "coal", 2.9, 1.05, 2), {"heap": [2.9, 1.05, 1.0]}),
    "earth_bank": (lambda l: heap(l, "earth", 1.9, 0.85, 7, 2.6), {"heap": [1.9, 0.85, 2.6]}), "bent_rails": (lambda l: bent_rails(l, 1), {}), "bent_rails_b": (lambda l: bent_rails(l, 6), {}), "loose_ties": (loose_ties, {}),
    "barricade": (barricade, {"boxes": [[0, 0.72, 0.0, 3.6, 1.45, 0.5]]}),
}
