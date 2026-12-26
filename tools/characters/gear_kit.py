# gear_kit - the building blocks of hats and worn things (D-216): rings, lofts, tubes, boxes, discs, where the cloth lies,
# and the one small picture (a swatch per material) all gear shares. Metres, x to the person's left, y up, z forward.
# Used by cast_gear.py. Depends on: numpy, Pillow, garment, cast_textures.
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

import cast_textures as ct
import garment as ga

# name: colour 0..1, gloss 0..1, weave ("felt" fine noise, "straw", "metal" brushed, "leather", "cloth", "fur", "plain")
SWATCH = {
    "felt_brown": ([0.30, 0.19, 0.11], 0.0, "felt"), "felt_black": ([0.075, 0.07, 0.07], 0.0, "felt"), "felt_tan": ([0.56, 0.42, 0.27], 0.0, "felt"),
    "felt_grey": ([0.36, 0.35, 0.33], 0.0, "felt"), "felt_white": ([0.80, 0.76, 0.68], 0.0, "felt"), "straw": ([0.78, 0.62, 0.34], 0.0, "straw"),
    "leather_brown": ([0.29, 0.16, 0.08], 0.35, "leather"), "leather_black": ([0.07, 0.06, 0.055], 0.45, "leather"), "leather_red": ([0.42, 0.10, 0.07], 0.35, "leather"),
    "gold": ([0.86, 0.60, 0.18], 0.95, "metal"), "silver": ([0.70, 0.70, 0.70], 0.95, "metal"), "steel": ([0.34, 0.35, 0.36], 0.8, "metal"),
    "white": ([0.86, 0.85, 0.81], 0.6, "plain"), "yellow": ([0.92, 0.70, 0.08], 0.6, "plain"), "orange": ([0.95, 0.30, 0.04], 0.45, "plain"),
    "black": ([0.035, 0.035, 0.04], 0.6, "plain"), "red": ([0.72, 0.07, 0.06], 0.3, "cloth"), "wine": ([0.34, 0.03, 0.07], 0.1, "cloth"),
    "blue": ([0.10, 0.24, 0.56], 0.1, "cloth"), "green": ([0.10, 0.36, 0.20], 0.1, "cloth"), "pink": ([0.92, 0.36, 0.52], 0.1, "cloth"),
    "teal": ([0.05, 0.48, 0.50], 0.1, "cloth"), "cream": ([0.84, 0.78, 0.64], 0.0, "cloth"), "olive": ([0.29, 0.29, 0.16], 0.0, "cloth"),
    "fur": ([0.90, 0.87, 0.80], 0.0, "fur"), "wood": ([0.52, 0.35, 0.19], 0.3, "wood"), "paper": ([0.88, 0.85, 0.76], 0.0, "plain"),
    "pearl": ([0.92, 0.89, 0.84], 0.9, "plain"), "ruby": ([0.70, 0.02, 0.06], 1.0, "plain"), "emerald": ([0.03, 0.50, 0.22], 1.0, "plain"),
    "glass": ([0.05, 0.055, 0.06], 1.0, "plain"), "visor": ([0.06, 0.52, 0.22], 1.0, "plain"), "mesh": ([0.80, 0.78, 0.72], 0.0, "straw"),
    "bandana": ([0.55, 0.10, 0.08], 0.0, "bandana"), "tweed": ([0.40, 0.33, 0.24], 0.0, "tweed"), "knit": ([0.62, 0.24, 0.12], 0.0, "knit"),
    "denim": ([0.20, 0.28, 0.42], 0.0, "cloth"), "print": ([0.86, 0.84, 0.78], 0.1, "print"), "stripe": ([0.95, 0.94, 0.90], 0.2, "stripe"),
    "canvas": ([0.44, 0.40, 0.28], 0.0, "cloth"), "knit_grey": ([0.34, 0.34, 0.36], 0.0, "knit"), "rust": ([0.38, 0.20, 0.11], 0.15, "felt"),
}
COLS, CELL = 7, 146   # 7 x 7 swatches in 1024


def picture(dst_colour, dst_gloss):
    n = 1024
    img, gl = np.full((n, n, 3), 90, np.float32), np.zeros((n, n), np.float32)
    y, x = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
    for k, (name, (col, gloss, weave)) in enumerate(SWATCH.items()):
        rng = np.random.default_rng(k + 5)
        f = ct._noise(np.stack([x.ravel(), y.ravel(), 0 * x.ravel()], 1).astype(np.float64) / 3.0 + 40, k).reshape(CELL, CELL)
        big = ct.cloud(np.stack([x.ravel(), y.ravel(), 0 * x.ravel()], 1).astype(np.float64) / 60 + 9, 1.0, k + 50).reshape(CELL, CELL)
        s = 1 + 0.12 * (big - 0.5) * 2
        c = np.tile(np.array(col, np.float32), (CELL, CELL, 1))
        fine = rng.normal(0, 1, (CELL, CELL)).astype(np.float32)
        if weave == "felt":
            s = s * (1 + 0.10 * (f - 0.5) + 0.05 * fine)
        elif weave == "straw":
            a, b = (x // 9 + y // 9) % 2, np.where((x // 9 + y // 9) % 2 == 0, y, x)
            s = s * (0.72 + 0.22 * a + 0.14 * np.sin(b * 2.1) + 0.04 * fine) * (1 - 0.35 * (((x % 9) < 1) | ((y % 9) < 1)))
        elif weave == "metal":
            s = s * (1 + 0.05 * rng.normal(0, 1, (CELL, 1)) + 0.12 * (f - 0.5))
        elif weave == "leather":
            s = s * (1 + 0.35 * (f - 0.5) + 0.05 * fine)
        elif weave in ("cloth", "knit"):
            p = 4 if weave == "cloth" else 10
            s = s * (0.88 + 0.16 * np.sin(x * 6.283 / p) * np.sin((y + (0 if p == 4 else 3 * np.abs(((x % p) / p) - 0.5) * 4)) * 6.283 / p) + 0.03 * fine)
        elif weave == "fur":
            s = s * (0.8 + 0.35 * ct._noise(np.stack([x.ravel() / 2, y.ravel() / 14, 0 * x.ravel()], 1).astype(np.float64) + 9, k).reshape(CELL, CELL))
            spot = ct._noise(np.stack([x.ravel() / 34, y.ravel() / 34, 0 * x.ravel()], 1).astype(np.float64) + 3, 77).reshape(CELL, CELL)
            c[spot > 0.80] = (0.06, 0.05, 0.05)   # ermine spots
        elif weave == "wood":
            s = s * (0.85 + 0.3 * ct._noise(np.stack([x.ravel() / 3, y.ravel() / 60, 0 * x.ravel()], 1).astype(np.float64) + 9, k).reshape(CELL, CELL))
        elif weave == "tweed":
            s = s * (0.8 + 0.4 * f + 0.10 * fine)
            c[((x + y) % 36 < 2)] = (0.52, 0.30, 0.16)
            c[((x - y) % 36 < 2)] = (0.24, 0.27, 0.24)
        elif weave == "bandana":
            d = np.hypot((x % 24) - 12, (y % 24) - 12)
            c[(d < 3) | ((d > 7) & (d < 8.4))] = (0.86, 0.82, 0.74)
        elif weave == "print":   # rows of small dark "type"
            row = (y % 13 > 4) & (y % 13 < 9) & (x > 12) & (x < CELL - 14 - 30 * ((y // 13) % 2))
            c[row & (rng.random((CELL, CELL)) < 0.62)] = (0.16, 0.16, 0.2)
        elif weave == "stripe":
            c[(x // 18) % 2 == 0] = (0.80, 0.10, 0.10)
        i, j = divmod(k, COLS)
        img[i * CELL:(i + 1) * CELL, j * CELL:(j + 1) * CELL] = np.clip(c * s[..., None], 0, 1) * 255
        gl[i * CELL:(i + 1) * CELL, j * CELL:(j + 1) * CELL] = 255 * gloss * np.clip(0.75 + 0.4 * f, 0, 1)
    Image.fromarray(img.astype(np.uint8)).save(dst_colour, quality=92)
    Image.fromarray(np.clip(gl, 0, 255).astype(np.uint8)).convert("RGB").save(dst_gloss, quality=90)


def cell(name, uv):
    """0..1 in a swatch to the picture (v up)."""
    i, j = divmod(list(SWATCH).index(name), COLS)
    q = 0.05 + 0.9 * np.clip(uv, 0, 1)
    return np.stack([(j + q[..., 0]) * CELL / 1024, 1 - (i + 1 - q[..., 1]) * CELL / 1024], -1)


def ping(k, every):
    """0 1 0 1 ... over `every` steps each: the swatch repeats mirrored along a strip."""
    t = (np.asarray(k, float) / every) % 2
    return np.where(t > 1, 2 - t, t)


def loft(rings, mat, closed=True, every=(2, 2)):
    """A skin over rings of n points each. mat: one swatch or one per strip. Returns (v, tri, uv per corner)."""
    r = np.array(rings, float)
    m, n = r.shape[:2]
    v = r.reshape(-1, 3)
    ti, uv = [], []
    for a in range(m - 1):
        name = mat if isinstance(mat, str) else mat[min(a, len(mat) - 1)]
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            q = [a * n + i, a * n + j, (a + 1) * n + j, (a + 1) * n + i]
            u = [ping(i, every[0]), ping(i + 1, every[0])]
            w = [ping(a, every[1]), ping(a + 1, every[1])]
            c = cell(name, np.array([[u[0], w[0]], [u[1], w[0]], [u[1], w[1]], [u[0], w[1]]], float))
            ti += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
            uv += [c[[0, 1, 2]], c[[0, 2, 3]]]
    return v, np.array(ti), np.array(uv)


def merge(parts):
    v, t, u, o = [], [], [], 0
    for a, b, c in parts:
        v.append(a)
        t.append(b + o)
        u.append(c)
        o += len(a)
    return np.vstack(v), np.vstack(t), np.vstack(u)


def tube(path, r, mat, sides=6, flat=1.0, up=None):
    """A round (flat < 1: ribbon-like) cord along points."""
    p = np.array(path, float)
    d = np.gradient(p, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    rings = []
    ref = np.array(up if up is not None else [0.0, 0.0, 1.0], float)
    for i in range(len(p)):
        k = ref[i] if ref.ndim == 2 else ref
        a = np.cross(d[i], k)
        a /= np.linalg.norm(a) + 1e-9
        b = np.cross(a, d[i])
        rr = r[i] if hasattr(r, "__len__") else r
        an = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        rings.append(p[i] + rr * (np.cos(an)[:, None] * a + flat * np.sin(an)[:, None] * b))
    return loft(rings, mat, every=(max(sides // 2, 1), 2))


def box(c, size, mat, frame=None, round_=0.0):
    """A block; frame: columns = its x, y, z axes. round_ > 0: edges cut off by that much."""
    f = np.eye(3) if frame is None else np.asarray(frame)
    h = np.array(size) / 2
    v, t, u = [], [], []
    q = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], float)
    for ax in range(3):
        for s in (1, -1):
            a, b = (ax + 1) % 3, (ax + 2) % 3
            p = np.zeros((4, 3))
            p[:, ax] = s * h[ax]
            p[:, a] = q[:, 0] * (h[a] - round_)
            p[:, b] = q[:, 1] * (h[b] - round_)
            o = len(v)
            v += list(p)
            t += [[o, o + 1, o + 2], [o, o + 2, o + 3]] if s > 0 else [[o, o + 2, o + 1], [o, o + 3, o + 2]]
            uv = q * 0.5 + 0.5
            if ax != 2:
                uv = uv[:, ::-1]
            u += [uv[[0, 1, 2]], uv[[0, 2, 3]]] if s > 0 else [uv[[0, 2, 1]], uv[[0, 3, 2]]]
    if round_:
        v2 = np.array(v)
        pt = {}
        for i, p in enumerate(v2):
            pt.setdefault(tuple((p > 0).astype(int)), []).append(i)
        o = len(v)
        for ax in range(3):   # the bevels between two sides
            a, b = (ax + 1) % 3, (ax + 2) % 3
            for sa in (1, -1):
                for sb in (1, -1):
                    k = []
                    for sc, first in ((-1, a), (1, a), (1, b), (-1, b)):
                        p = np.zeros(3)
                        p[ax] = sc * (h[ax] - round_)
                        p[a] = sa * (h[a] - (0 if first == a else round_))
                        p[b] = sb * (h[b] - (round_ if first == a else 0))
                        k.append(p)
                    o = len(v)
                    v += k
                    fl = sa * sb > 0
                    t += [[o, o + 1, o + 2], [o, o + 2, o + 3]] if fl else [[o, o + 2, o + 1], [o, o + 3, o + 2]]
                    u += [np.array([[0.1, 0.5], [0.9, 0.5], [0.9, 0.6]])] * 2
    return np.array(v) @ f.T + np.asarray(c), np.array(t), cell(mat, np.array(u))


def disc(c, n, r, mat, thick=0.003, sides=16, dome=0.0, star=0, up=None):
    """A round plate (star: that many points) facing n."""
    n = np.asarray(n, float) / np.linalg.norm(n)
    up = np.array([0, 1.0, 0]) if up is None else np.asarray(up, float)
    a = np.cross(up, n)
    a /= np.linalg.norm(a) + 1e-9
    b = np.cross(n, a)
    k = star * 2 if star else sides
    an = np.pi / 2 + np.linspace(0, 2 * np.pi, k, endpoint=False)
    rr = np.where(np.arange(k) % 2 == 0, r, r * 0.45) if star else np.full(k, r)
    rim = np.cos(an)[:, None] * a * rr[:, None] + np.sin(an)[:, None] * b * rr[:, None]
    c = np.asarray(c, float)
    v = np.vstack([c + rim, c + rim + n * thick, c + rim * 0.999 + n * thick, (c + n * (thick + dome))[None]])
    t, u = [], []
    side = cell(mat, np.array([[0.4, 0.4], [0.6, 0.4], [0.6, 0.6], [0.4, 0.6]]))
    for i in range(k):
        j = (i + 1) % k
        t += [[i, j, k + j], [i, k + j, k + i], [2 * k + i, 2 * k + j, 3 * k]]
        f = lambda q: np.array([0.5 + 0.48 * np.cos(an[q]) * rr[q] / r, 0.5 + 0.48 * np.sin(an[q]) * rr[q] / r])
        u += [side[[0, 1, 2]], side[[0, 2, 3]], cell(mat, np.array([f(i), f(j), [0.5, 0.5]]))]
    return v, np.array(t), np.array(u)


class Figure:
    """A dressed person to put things on: the outer surface of skin and clothes, the head's outline."""

    def __init__(self, body, pieces, hair=None):
        self.body, self.hair = body, hair
        self.v = np.vstack([body.v] + [q[1] for q in pieces])
        self.n = np.vstack([body.n] + [ga.normals(q[1], ga.triangles(q[2])[0]) for q in pieces])
        self.w = np.vstack([body.w] + [q[4] for q in pieces])
        low = [b.lower() for b in body.bones]
        self.low = low
        limb = [i for i, b in enumerate(low) if b.split("_")[0] in ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")]
        self.arm = self.w[:, limb].sum(1)
        self.chin = self.w[:, low.index("head")] > 0.4
        skull = body.v[body.w[:, low.index("head")] > 0.6]
        self.skull = skull
        self.top = skull[:, 1].max()
        eye = body.eye
        self.eye = eye
        self.mid = np.array([0.0, eye[1], (skull[:, 2].max() + skull[:, 2].min()) / 2 - 0.004])

    def front(self, x, y, out=0.004, sign=1, spread=0.022):
        """The outermost point of the clothes at x, y on the front (sign -1: the back) of the trunk, and its normal."""
        ok = (self.arm < 0.35) & ~self.chin & (self.n[:, 2] * sign > 0.05)
        d = np.hypot(self.v[ok, 0] - x, self.v[ok, 1] - y)
        for s in (spread, spread * 2, spread * 4):
            near = d < s
            if near.sum() > 3:
                break
        z, w = self.v[ok][near][:, 2] * sign, np.exp(-(d[near] / (s * 0.5)) ** 2)
        best = z > np.average(z, weights=w) - 0.012
        zz = np.average(z[best], weights=w[best] + 1e-6)
        zz = max(zz, np.percentile(z[d[near] < s * 0.6], 92) if (d[near] < s * 0.6).any() else zz)
        nn = (self.n[ok][near][best] * w[best][:, None]).sum(0)
        nn /= np.linalg.norm(nn) + 1e-9
        p = np.array([x, y, zz * sign])
        return p + nn * out, nn

    def neck_loop(self, low, wide=0.075, out=0.004, k=15, at=0.0):
        """A cord from the nape over both sides of the neck down to a point `low` m under the neck joint in front."""
        n = self.body.joint["neck_01"]
        pts, ups = [], []
        for t in np.linspace(-1, 1, k * 2 + 1):
            a = abs(t)
            x = np.sign(t) * wide * np.sin(np.pi * (1 - a) ** 0.8 * 0.94) if a > 0 else 0.0
            x = np.sign(t) * wide * np.interp(a, [0, 0.25, 0.55, 0.8, 1.0], [0, 0.55, 1.0, 0.95, 0.0])
            y = n[1] + at + np.interp(a, [0, 0.55, 0.8, 1.0], [-low, -0.02, 0.045, 0.05])
            if a < 0.62:
                p, nn = self.front(x, y, out)
            else:   # round the neck: outermost surface along the ray from the neck's middle
                c = np.array([0.0, y, n[2]])
                d = np.array([np.sign(t) * np.interp(a, [0.62, 0.8, 1], [1, 0.95, 0.0]), 0, np.interp(a, [0.62, 0.8, 1], [0.35, -0.3, -1])])
                d /= np.linalg.norm(d)
                q = self.v[(np.abs(self.v[:, 1] - y) < 0.012) & (self.arm < 0.3)] - c
                on = (q @ d > 0) & (np.linalg.norm(q - (q @ d)[:, None] * d, axis=1) < 0.02) & (np.abs(q[:, 0]) < 0.12)
                p, nn = c + d * ((q[on] @ d).max() if on.any() else 0.06) + d * out, d
            pts.append(p)
            ups.append(nn)
        pts, ups = np.array(pts), np.array(ups)
        for _ in range(2):   # a cord lies straight over small folds
            pts[1:-1] = pts[1:-1] * 0.5 + (pts[:-2] + pts[2:]) * 0.25
        return pts + ups * 0.002, ups

    def girdle(self, y, out=0.004, n=40, tilt=0.0):
        """A ring of points round the trunk at height y."""
        c = np.array([0, y, np.median(self.v[(np.abs(self.v[:, 1] - y) < 0.03) & (self.arm < 0.2)][:, 2])])
        q = self.v[(np.abs(self.v[:, 1] - y) < 0.03) & (self.arm < 0.2)] - c
        an = np.linspace(0, 2 * np.pi, n, endpoint=False)
        out_ = []
        for a in an:
            d = np.array([np.sin(a), 0, np.cos(a)])
            on = (q @ d > 0) & (np.abs(q @ np.array([np.cos(a), 0, -np.sin(a)])) < 0.035)
            out_.append((q[on] @ d).max() if on.any() else 0.12)
        r = np.array(out_)
        r = np.maximum(r, (np.roll(r, 1) + np.roll(r, -1)) / 2)
        return np.stack([c[0] + np.sin(an) * (r + out), np.full(n, y) + tilt * np.cos(an), c[2] + np.cos(an) * (r + out)], 1)

    def head_ring(self, up, tilt, clear, n=40, band=0.012, hair=True):
        """The head's outline in a plane `up` m over the eyes, tilted back by `tilt` (rad): (frame, middle, radius per angle)."""
        c, s = np.cos(tilt), np.sin(tilt)
        f = np.array([[1, 0, 0], [0, c, -s], [0, s, c]]).T   # columns: x, up, forward
        f = np.stack([[1.0, 0, 0], [0, c, -s], [0, s, c]], 1)
        o = self.mid + np.array([0, up, 0])
        pts = self.skull if self.hair is None or not hair else np.vstack([self.skull, self.hair])
        q = (pts - o) @ f
        an = np.linspace(0, 2 * np.pi, n, endpoint=False)
        r = np.zeros(n)
        sel = q[(q[:, 1] > -band) & (q[:, 1] < band * 2.5)]
        rad, a = np.hypot(sel[:, 0], sel[:, 2]), np.arctan2(sel[:, 0], sel[:, 2])
        for i, t in enumerate(an):
            near = np.abs((a - t + np.pi) % (2 * np.pi) - np.pi) < 0.16
            r[i] = np.percentile(rad[near], 97) if near.any() else 0
        r = np.where(r > 0, r, r[r > 0].mean())
        for _ in range(3):
            r = np.maximum(r, 0) * 0.5 + (np.roll(r, 1) + np.roll(r, -1)) * 0.25
        return f, o, an, r + clear
