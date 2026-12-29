# car_hull.py (D-225) - the shape of one car body from its numbers: six smooth surfaces (side, nose, hood, windscreen, roof, back glass, deck, tail), the lines where they
# meet and the rounded edges between them. car_body.py cuts the panels out of it. s = metres behind the front bumper, x = to the driver's side, y = up.
# Depends on: car_kit.py.
import numpy as np
from car_kit import *

BELT_STEP = 0.028  # height over which the shoulder steps in to the glass


def grown(g):
    """3 mm larger, so that a panel reaches under the rounded edge beside it (no light through the seam)."""
    return max(polys((g if g.is_valid else g.buffer(0)).buffer(0.003, join_style=2)), key=lambda p: p.area)


class Hull:
    def __init__(self, d):
        self.d = d
        self.L = d["L"]
        g = lambda k, v=0.0: crv(d.get(k, v))
        self.plan, self.rocker, self.belt = g("plan"), g("rocker"), g("belt")
        self.ledge, self.narrow = g("ledge", 0.02), g("narrow", 0.0)
        self.tumble, self.rail = d.get("tumble", 0.12), d["rail"]
        self.hood_c, self.roof_c = g("hood"), g("roof")
        self.deck_c = g("deck") if "deck" in d else None
        self.crown, self.crown_p = d.get("crown", 0.05), d.get("crown_p", 2.4)
        self.hood_p = d.get("hood_p", 2.6)
        self.nose_c, self.nose_w = g("nose"), g("nose_w", 0.0)
        self.tail_c, self.tail_w = g("tail"), g("tail_w", 0.0)
        self.two_box = "back" not in d
        H = np.linspace(0, 1, 81)
        self._ps = np.array([p[0] for p in d["prof"]], float)
        self._pt = np.array([crv(p[1])(H) for p in d["prof"]])
        self.side = Chart(lambda s, y: np.stack([self.S(s, y), y, self.L / 2 - s], 1), (1, 0, 0), scale=(0.8, 1.2))
        self.nose = Chart(lambda x, y: np.stack([x, y, self.L / 2 - self.N(x, y)], 1), (0, 0, 1))
        self.hood = Chart(lambda s, x: np.stack([x, self.H(s, x), self.L / 2 - s], 1), (0, 1, 0), scale=(0.7, 1.0))
        self.wind = Chart(lambda x, y: np.stack([x, y, self.L / 2 - self.W(x, y)], 1), (0, 0.5, 1), scale=(1.0, 0.7))
        self.roof = Chart(lambda s, x: np.stack([x, self.R(s, x), self.L / 2 - s], 1), (0, 1, 0), scale=(0.7, 1.0))
        self.back = Chart(lambda x, y: np.stack([x, y, self.L / 2 - self.B(x, y)], 1), (0, 0.5, -1), scale=(1.0, 0.7))
        self.tail = Chart(lambda x, y: np.stack([x, y, self.L / 2 - self.T(x, y)], 1), (0, 0, -1))
        self.deck = Chart(lambda s, x: np.stack([x, self.D(s, x), self.L / 2 - s], 1), (0, 1, 0), scale=(0.7, 1.0))
        self._edges()

    # ---- surfaces
    def S(self, s, y):
        s, y = np.asarray(s, float), np.asarray(y, float)
        r, b = self.rocker(s), self.belt(s)
        h = np.clip((y - r) / np.maximum(b - r, 0.05), 0, 1) * 80
        i = np.minimum(h.astype(int), 79)
        f = h - i
        t = self._pt
        rows = t[:, i] * (1 - f) + t[:, i + 1] * f  # stations x n
        if len(self._ps) == 1:
            ins = rows[0]
        else:
            k = np.clip(np.searchsorted(self._ps, s) - 1, 0, len(self._ps) - 2)
            u = np.clip((s - self._ps[k]) / (self._ps[k + 1] - self._ps[k]), 0, 1)
            u = u * u * (3 - 2 * u)
            n = np.arange(len(s)) if s.ndim else 0
            ins = rows[k, n] * (1 - u) + rows[k + 1, n] * u
        up = np.clip((y - b) / np.maximum(self.rail - b, 0.05), 0, 1.4)
        q = np.clip((y - b) / BELT_STEP, 0, 1)
        return self.plan(s) - ins - np.where(y > b, self.ledge(s) * q * q * (3 - 2 * q) + (self.tumble + self.narrow(s)) * up ** 1.25, 0)

    def N(self, x, y):
        return self.nose_c(y) + self.nose_w(np.abs(x))

    def T(self, x, y):
        return self.L - self.tail_c(y) - self.tail_w(np.abs(x))

    def _slant(self, k, x, y):
        s0, y0, s1, y1, wrap, bow = k
        f = (y - y0) / (y1 - y0)
        return s0 + (s1 - s0) * f + np.sign(s1 - s0) * -bow * 4 * np.clip(f, 0, 1) * np.clip(1 - f, 0, 1) + wrap * np.abs(x / 0.7) ** 2.2

    def W(self, x, y):
        return self._slant(self.d["wind"], x, y)

    def B(self, x, y):
        return self.T(x, y) if self.two_box else self._slant(self.d["back"], x, y)

    def _top(self, c, s, x, p):
        e = self.belt(s)
        w = np.maximum(self.S(s, e), 0.2)
        return c(s) - (c(s) - e) * np.clip(np.abs(x) / w, 0, 1.2) ** p

    def H(self, s, x):
        return self._top(self.hood_c, np.asarray(s, float), np.asarray(x, float), self.hood_p)

    def D(self, s, x):
        s, x = np.asarray(s, float), np.asarray(x, float)
        if self.deck_c is None:  # pickup bed: the top of its rails
            return self.belt(s) + 0 * x
        return self._top(self.deck_c, s, x, self.d.get("deck_p", self.hood_p))

    def R(self, s, x):
        return self.roof_c(s) - self.crown * (np.abs(x) / self.d.get("roof_hw", 0.65)) ** self.crown_p

    # ---- lines where they meet
    def _solve(self, fs, start, n=80, damp=0.6):
        """start = dict of arrays s, x, y; fs = dict name -> function(s, x, y); repeated until they agree."""
        v = dict(start)
        for _ in range(n):
            for k, f in fs.items():
                v[k] = v[k] * (1 - damp) + f(v["s"], v["x"], v["y"]) * damp
        return v

    def _edges(self):
        d = self.d
        o = lambda v, n=1: np.full(n, float(v))
        side = lambda s, x, y: self.S(s, y)
        dc, ds, dp, dr = d.get("r_corner", 0.05), d.get("r_shoulder", 0.04), d.get("r_pillar", 0.022), d.get("r_rail", 0.03)
        dh = d.get("r_nose", 0.03)
        dt = d.get("r_tail", dh)
        self.r = dict(corner=dc, shoulder=ds, pillar=dp, rail=dr, nose=dh, tail=dt)
        yb = d.get("bottom_f", 0.30)
        yr = d.get("bottom_r", 0.30)
        # corner points
        self.pf = self._solve({"x": side, "s": lambda s, x, y: self.N(x, y), "y": lambda s, x, y: self.belt(s)}, dict(s=o(0.1), x=o(0.7), y=o(0.7)))
        self.a0 = self._solve({"x": side, "s": lambda s, x, y: self.W(x, y), "y": lambda s, x, y: self.belt(s)}, dict(s=o(d["wind"][0]), x=o(0.7), y=o(0.9)))
        self.r0 = self._solve({"x": side, "s": lambda s, x, y: self.W(x, y), "y": lambda s, x, y: self.R(s, x)}, dict(s=o(d["wind"][2]), x=o(0.6), y=o(self.rail)))
        self.r1 = self._solve({"x": side, "s": lambda s, x, y: self.B(x, y), "y": lambda s, x, y: self.R(s, x)}, dict(s=o(self.L - 0.5 if self.two_box else d["back"][2]), x=o(0.6), y=o(self.rail)))
        if not self.two_box:
            self.c0 = self._solve({"x": side, "s": lambda s, x, y: self.B(x, y), "y": lambda s, x, y: self.belt(s)}, dict(s=o(d["back"][0]), x=o(0.7), y=o(0.9)))
            self.pr = self._solve({"x": side, "s": lambda s, x, y: self.T(x, y), "y": lambda s, x, y: self.belt(s)}, dict(s=o(self.L - 0.05), x=o(0.7), y=o(0.8)))

        def up(fn, y0, y1, n, s0):  # an edge followed by height
            y = np.linspace(y0, y1, n)
            v = self._solve({"x": side, "s": lambda s, x, yy: fn(x, yy)}, dict(s=np.full(n, float(s0)), x=np.full(n, 0.7), y=y))
            return np.stack([v["s"], v["x"], y], 1)

        def along(s0, s1, n, belt):
            s = np.linspace(s0, s1, n)
            if belt:
                y = self.belt(s)
            else:
                v = self._solve({"x": side, "y": lambda ss, x, y: self.R(ss, x)}, dict(s=s, x=np.full(n, 0.6), y=np.full(n, float(self.rail))))
                y = v["y"]
            return np.stack([s, self.S(s, y), y], 1)

        one = lambda p, k: float(p[k][0])
        E = {}
        E["fc"] = up(self.N, yb, one(self.pf, "y") - dh, 9, 0.1)                              # front corner, going up
        E["fender"] = along(one(self.pf, "s") + dc, one(self.a0, "s"), 13, True)
        E["a"] = up(self.W, one(self.a0, "y") + 0.012, one(self.r0, "y") - dr, 8, one(self.a0, "s"))
        E["rail"] = along(one(self.r0, "s") + dp, one(self.r1, "s") - dp, 13, False)
        if self.two_box:
            E["c"] = up(self.B, one(self.r1, "y") - dr, yr, 16, self.L - 0.2)
        else:
            E["c"] = up(self.B, one(self.r1, "y") - dr, one(self.c0, "y") + 0.012, 8, one(self.c0, "s"))
            E["deck"] = along(one(self.c0, "s"), one(self.pr, "s") - dc, 10, True)
            E["rc"] = up(self.T, one(self.pr, "y") - dt, yr, 9, self.L - 0.1)
        self.E = E
        # the same lines moved in on both surfaces: (points on the side chart, points on the other chart)
        self.trim = {}
        for k, e in E.items():
            dd = {"fc": dc, "rc": dc, "fender": ds, "deck": ds, "a": dp, "rail": dr, "c": dp}[k]
            if k == "c" and self.two_box:
                dd = dp + (dc - dp) * np.clip((self.belt(self.L) - e[:, 2]) / 0.25 + 0.6, 0, 1)
            a = offset2(e[:, [0, 2]], -np.broadcast_to(dd, (len(e),)))
            up_down = k in ("fc", "rc", "a", "c")
            if k in ("fc", "rc"):
                a[:, 1] = e[:, 2]
            if k in ("fender", "deck", "rail"):
                a[:, 0] = e[:, 0]
            b = np.stack([e[:, 1] - dd, e[:, 2]], 1) if up_down else np.stack([e[:, 0], e[:, 1] - dd], 1)
            self.trim[k] = [a, b]
        joinp = lambda k1, i1, k2, i2, w: self._meet(k1, i1, k2, i2, w)
        joinp("fc", -1, "fender", 0, 0)
        joinp("a", -1, "rail", 0, 0)
        joinp("rail", -1, "c", 0, 0)
        if not self.two_box:
            joinp("deck", -1, "rc", 0, 0)
        # cross edges over the car's width
        def across(top, face, dz, xe, n=17):
            x = np.linspace(-1, 1, n) * xe
            v = self._solve({"y": lambda s, x, y: top(s, x), "s": lambda s, x, y: face(x, y)}, dict(s=np.full(n, dz[0]), x=x, y=np.full(n, dz[1])))
            return np.stack([v["s"], x, v["y"]], 1)

        X = {}
        X["hood_front"] = across(self.H, self.N, (0.1, 0.7), one(self.pf, "x") - dc)
        X["wind_base"] = across(self.H, self.W, (d["wind"][0], d["wind"][1]), one(self.a0, "x") - dp)
        X["roof_front"] = across(self.R, self.W, (d["wind"][2], self.rail), one(self.r0, "x") - dp)
        X["roof_back"] = across(self.R, self.B, (one(self.r1, "s"), self.rail), one(self.r1, "x") - dp)
        if not self.two_box:
            X["back_base"] = across(self.D, self.B, (d["back"][0], 0.9), one(self.c0, "x") - dp)
            X["deck_back"] = across(self.D, self.T, (self.L - 0.05, 0.8), one(self.pr, "x") - dc)
        self.X = X

    def _meet(self, k1, i1, k2, i2, w):
        m = (self.trim[k1][w][i1] + self.trim[k2][w][i2]) / 2
        self.trim[k1][w][i1] = m
        self.trim[k2][w][i2] = m

    # ---- regions the panels are cut from
    def region_side(self):
        keys = ["fc", "fender", "a", "rail", "c"] + ([] if self.two_box else ["deck", "rc"])
        top = np.vstack([self.trim[k][0] for k in keys])
        s0, s1 = top[0, 0], top[-1, 0]
        s = np.linspace(s1, s0, 40)
        low = np.stack([s, self.rocker(s)], 1)
        a = Polygon(np.vstack([top, low[1:-1]]))
        return grown(a)

    def region_cross(self, upper, lower_y, edge, chart_x_y=True, d_up=0.0, cut=None):
        """Face between the two edges `edge` (its x at each height), under the cross edge `upper`."""
        e = self.trim[edge][1]
        e = e[np.argsort(e[:, 1])]
        if cut is not None:
            e = e[e[:, 1] >= cut]
        u = self.X[upper]
        right = e.copy()
        top = np.stack([u[::-1, 1], u[::-1, 2] - d_up], 1)
        left = np.stack([-e[::-1, 0], e[::-1, 1]], 1)
        pts = [right, top, left]
        if isinstance(lower_y, np.ndarray):
            pts.append(np.stack([lower_y[:, 1], lower_y[:, 2]], 1))
        g = Polygon(np.vstack(pts))
        return grown(g)

    def region_top(self, front, back, edges, d_front=0.0, d_back=0.0):
        """Hood / roof / deck in (s, x): between two cross edges, sides from the trimmed edges."""
        e = np.vstack([self.trim[k][1] for k in edges])
        f, b = self.X[front], self.X[back]
        e = e[(e[:, 0] > f[-1, 0] + d_front - 0.002) & (e[:, 0] < b[-1, 0] - d_back + 0.002)]
        pts = [np.stack([f[:, 0] + d_front, f[:, 1]], 1), e, np.stack([b[::-1, 0] - d_back, b[::-1, 1]], 1), np.stack([e[::-1, 0], -e[::-1, 1]], 1)]
        g = Polygon(np.vstack(pts))
        return grown(g)

    # ---- rounded edges
    CH = {"fc": "nose", "fender": "hood", "a": "wind", "rail": "roof", "c": "back", "deck": "deck", "rc": "tail"}

    def edge_strip(self, keys, segs=3, every=1):
        A, Na, C, B, Nb = [], [], [], [], []
        for k in keys:
            a, b = self.trim[k]
            e = self.E[k]
            i = np.unique(np.r_[np.arange(0, len(e), every), len(e) - 1])
            ch = getattr(self, self.CH[k])
            A.append(self.side.at(a[i])); Na.append(self.side.normal(a[i]))
            C.append(np.stack([e[i, 1], e[i, 2], self.L / 2 - e[i, 0]], 1))
            B.append(ch.at(b[i])); Nb.append(ch.normal(b[i]))
        return fillet(*[np.vstack(q) for q in (A, Na, C, B, Nb)], segs=segs)

    def cross_strip(self, name, face, top, d_face, d_top, segs=3, every=1, sign=1):
        """Rounded edge over the width; sign +1: the top lies behind the face (hood front), -1: before it (deck back)."""
        e = self.X[name][::every]
        a, b = np.stack([e[:, 1], e[:, 2] - d_face], 1), np.stack([e[:, 0] + sign * d_top, e[:, 1]], 1)
        C = np.stack([e[:, 1], e[:, 2], self.L / 2 - e[:, 0]], 1)
        return fillet(face.at(a), face.normal(a), C, top.at(b), top.normal(b), segs)

    def corner(self, up_key, up_i, along_key, along_i, cross, face, top, d_face, d_top, sign, segs=3):
        """The rounded tip where three edges meet (fender tip, roof corner)."""
        qa = self.trim[up_key][0][up_i][None]
        a, na = self.side.at(qa)[0], self.side.normal(qa)[0]
        x = self.X[cross][-1]
        qb = self.trim[along_key][1][along_i][None]
        b, nb = top.at(qb)[0], top.normal(qb)[0]
        qc = self.trim[up_key][1][up_i][None]
        c, nc = face.at(qc)[0], face.normal(qc)[0]
        to3 = lambda e: np.array([e[1], e[2], self.L / 2 - e[0]])
        cab, cca, cbc = to3(self.E[along_key][along_i]), to3(self.E[up_key][up_i]), to3(x)
        P, N, idx = [], [], {}
        n = segs
        for i in range(n + 1):
            for j in range(n + 1 - i):
                u, v = i / n, j / n
                w = 1 - u - v
                idx[(i, j)] = len(P)
                P.append(u * u * a + v * v * b + w * w * c + 2 * u * v * cab + 2 * v * w * cbc + 2 * u * w * cca)
                m = u * na + v * nb + w * nc
                N.append(m / np.linalg.norm(m))
        F = []
        for i in range(n):
            for j in range(n - i):
                F.append((idx[(i, j)], idx[(i + 1, j)], idx[(i, j + 1)]))
                if j < n - i - 1:
                    F.append((idx[(i + 1, j)], idx[(i + 1, j + 1)], idx[(i, j + 1)]))
        P, N, F = np.array(P), np.array(N), np.array(F)
        return P, orient(P, F, N), np.zeros((len(P), 2)), N
