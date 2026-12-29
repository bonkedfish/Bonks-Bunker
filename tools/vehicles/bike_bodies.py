# bike_bodies.py (D-223) - tanks, seats, side covers, fairings, bags and the small body parts. Depends on: bike_kit.py, bike_parts.py.
from bike_parts import *


def side_decal(z, y, w, h):
    """UV2 of a badge seen from the side, middle at (z, y): reads left to right on both sides of the bike."""
    def f(P):
        s = np.where(P[:, 0] >= 0, -1.0, 1.0)
        return np.stack([0.5 + (P[:, 2] - z) * s / w, 0.5 - (P[:, 1] - y) / h], 1)
    return f


def split(mesh, test):
    """Cuts a mesh's triangles in two by a test of their middles: (inside, outside). test(place, uv)."""
    P, F, T = mesh
    k = test(P[F].mean(1), np.where(np.ptp(T[F], axis=1) > 0.5, 0.0, T[F].mean(1)))
    return (P, F[k], T), (P, F[~k], T)


def tank(m, st, ends=(0.03, 0.03), cell=1, decal=None, two_tone=None, mat="paint", mat2="trim", n=(40, 40), cap=None, cap_r=0.032, cap_mat="chrome", part="body"):
    mesh = loft(st, n[0], n[1], ends)
    pieces = [(mesh, mat)]
    if two_tone is not None and m.level > 0:
        a, b = split(mesh, two_tone)
        pieces = [(a, mat2), (b, mat)]
    for q, mt in pieces:
        m.add(q, mt, 0, cell if decal else 0, uv2=decal, angle=70, part=part)
    if cap is not None:
        c = np.asarray(cap, float)
        if cap_mat == "flush":
            m.add(cyl(c - Y * 0.004, c + Y * 0.004, 0.044, 28, None, 0.002), "alu", 1, part=part)
            for i in range(7):
                a = i * 2 * np.pi / 7
                bolt(m, c + V(math.cos(a), 0, math.sin(a)) * 0.037 + Y * 0.004, Y, 0.0035, 0.002, part=part)
            m.add(cyl(c + Y * 0.004, c + Y * 0.008, 0.024, 20, None, 0.002), "case", 2, part=part)
        else:
            m.add(lathe([(-0.006, 0), (-0.006, cap_r * 1.08), (0.002, cap_r * 1.08), (0.004, cap_r), (0.018, cap_r * 0.97), (0.024, cap_r * 0.80), (0.026, 0)], c, Y, 28), cap_mat, 1, part=part)
            m.add(cyl(c + Y * 0.024, c + Y * 0.029, 0.009, 10), "steel", 2, part=part)
    return mesh


def seat(m, st, ends=(0.03, 0.03), mat="seat", welt=True, n=(30, 26), part="body", strap=None):
    """Upholstered seat. UV = metres (along, round), the shader stitches it."""
    P, F, T = loft(st, n[0], n[1], ends)
    s = np.asarray(st, float)
    m.add((P, F, np.stack([P[:, 2], P[:, 0]], 1)), mat, 0, angle=60, part=part, uv2=np.stack([np.full(len(P), 0.3), np.zeros(len(P))], 1))
    if welt:
        q = smooth_rows(s, seg(24, 4))
        for sd in (-1, 1):
            m.add(tube([(sd * (r[2] * 0.985 + 0.001), r[1] - 0.004, r[0]) for r in q], 0.0042, 6), "plastic", 2, part=part)
    if strap is not None:
        r = smooth_rows(s, 60)
        i = np.argmin(np.abs(r[:, 0] - strap))
        z, y, w, tp = r[i, 0], r[i, 1], r[i, 2], r[i, 3]
        e = r[i, 5]
        g = []
        for zz in (z - 0.019, z + 0.019):
            a = np.linspace(-0.12, np.pi + 0.12, seg(18, 6))
            c, sn = np.cos(a), np.sin(a)
            g.append(np.stack([np.sign(c) * np.abs(c) ** (2 / e) * (w + 0.004), y + np.sign(sn) * np.abs(sn) ** (2 / e) * (tp + 0.005), np.full(len(a), zz)], 1))
        m.add(outward(sheet, g, 0.003, None, V(0, y - 0.1, z)), "plastic", 2, part=part)


def panel(m, rows, thick, mat, inside, cell=0, decal=None, lod=0, part="body", n=(14, 10), both=False, angle=50):
    """Curved panel through rows of points (each row the same number of points), smoothed both ways."""
    R = [curve(r, seg(n[1], 3)) for r in rows]
    G = np.array([curve([R[k][j] for k in range(len(R))], seg(n[0], 3)) for j in range(len(R[0]))])
    G = np.swapaxes(G, 0, 1)
    s = outward(sheet, G, thick, None, inside)
    m.add(s, mat, lod, cell if decal else 0, uv2=decal, part=part, angle=angle, both=both)
    return G


def edge_of(G, which):
    return {"top": G[0], "bottom": G[-1], "front": G[:, 0], "back": G[:, -1]}[which]


def saddlebag(m, side, z0, z1, y0, y1, x_in, w, mat="paint", lid_mat="paint", cell=0, decal=None, part="body", latch=True, round_=0.05, lid=0.24):
    """Hard case with a lid, its lower rear corner swept up."""
    L, H = z1 - z0, y1 - y0
    x = side * x_in
    fwd = lambda z: -(z)
    o = [(-z0, y0 + 0.02, round_), (-z0, y1, round_), (-z1, y1 - 0.02, round_), (-z1 + 0.03, y0 + 0.07, round_ * 1.6), (-z1 + 0.17, y0, round_ * 1.6)]
    cut = y1 - lid * H
    q = outline(o, 0, 6)
    a = X * side
    qq = q if side > 0 else (q * [-1, 1])[::-1]
    c = V(x, 0, 0)
    k = [0.0, 0.10, 0.55, 0.86, 1.0]
    ins = [0.012, 0.0, 0.0, 0.010, 0.034]
    u = np.cross(Y, a)
    rows = []
    for f, i in zip(k, ins):
        e = inset(qq, i)
        rows.append(c + a * w * f + e[:, :1] * u + e[:, 1:2] * Y)
    g = grid(np.array(rows))
    top, bot = split(g, lambda M, U: M[:, 1] > cut)
    m.add(top, lid_mat, 0, part=part, angle=50)
    m.add(bot, mat, 0, cell if decal else 0, uv2=decal, part=part, angle=50)
    # the gap under the lid, latch and hinge
    ring = inset(qq, -0.0012)
    seam = [p for p in ring if abs(p[1] - cut) < 9]
    m.add(box(V(x + side * w * 0.55, cut, (z0 + z1) / 2), (w * 0.95, 0.005, L * 0.985), 0.03), "plastic", 1, part=part)
    if latch:
        m.add(box(V(x + side * (w + 0.002), cut - 0.004, (z0 + z1) / 2 - 0.02), (0.010, 0.040, 0.055), 0.005, None, 0.003), "chrome", 1, part=part)
        m.add(cyl(V(x + side * (w + 0.006), cut - 0.004, (z0 + z1) / 2 - 0.02), V(x + side * (w + 0.010), cut - 0.004, (z0 + z1) / 2 - 0.02), 0.008, 10), "steel", 2, part=part)


def windscreen(m, rows, part="steer", n=(12, 14), rim=None, inside=(0, 1.0, 0)):
    G = panel(m, rows, 0.004, "glass", inside, part=part, n=n, lod=1, angle=80)
    if rim:
        for w in ("top", "front", "back"):
            m.add(tube(edge_of(G, w), 0.004, 6), rim, 2, part=part)
    return G


def crash_bar(m, pts, r=0.0135, mat="chrome", both=True, fillet=0.09):
    m.add(tube(bent(pts, fillet, 7), r, 14), mat, 0, both=both)


def patch(m, G, r0, r1, c0, c1, off, mat, part="body", lod=1, thick=0.004, both=False, cell=0, uv2=None, inside=(0, 0.6, 0), n=(8, 10)):
    """A piece of an existing panel's surface (rows r0..r1, columns c0..c1, 0..1), lifted by off: lamps, stripes, vents that follow the curve."""
    k, q = G.shape[:2]
    def at(r, c):
        r, c = r * (k - 1), c * (q - 1)
        i, j = min(int(r), k - 2), min(int(c), q - 2)
        a, b = r - i, c - j
        return (G[i, j] * (1 - a) + G[i + 1, j] * a) * (1 - b) + (G[i, j + 1] * (1 - a) + G[i + 1, j + 1] * a) * b
    a, b = seg(n[0], 3), seg(n[1], 3)
    lo = lambda v, t: (v[0] * (1 - t) + v[1] * t) if hasattr(v, "__len__") else v
    H = np.array([[at(lo(r0, j / (b - 1)) * (1 - i / (a - 1)) + lo(r1, j / (b - 1)) * i / (a - 1), c0 + (c1 - c0) * j / (b - 1)) for j in range(b)] for i in range(a)])
    N = np.cross(np.gradient(H, axis=1), np.gradient(H, axis=0))
    N /= np.maximum(np.linalg.norm(N, axis=2), 1e-9)[..., None]
    if (N[a // 2, b // 2] @ (H[a // 2, b // 2] - np.asarray(inside, float))) < 0:
        N = -N
    H = H + N * off
    uv = np.stack(np.meshgrid(np.linspace(-1, 1, b), np.linspace(-1, 1, a)), -1)
    m.add(outward(sheet, H, thick, uv, inside), mat, lod, cell, uv2=uv2, part=part, angle=60, both=both)
    return H


def rails(m, paths, r, mat="frame", fillet=0.07, sides=13, part="body", lod=0):
    """Frame tubes, each given for the right side and mirrored."""
    for p in paths:
        m.add(tube(bent([V(*q) for q in p], fillet, 5), r, sides), mat, lod, part=part, both=True)


def stay(m, a, b, r=0.005, mat="chrome", part="body", both=True, lod=1):
    m.add(tube([V(*a), V(*b)], r, 8), mat, lod, part=part, both=both)


def ports(P0, L):
    return lambda P: np.clip(1 - np.min([np.linalg.norm(P - p, axis=1) for p in P0], axis=0) / L, 0, 1)
