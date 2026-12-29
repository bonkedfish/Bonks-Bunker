# car_body.py (D-225) - cuts one car body out of its hull: fenders, doors with window frames, hood, trunk lid, roof, pillars, glass, wheel arches with depth, panel gaps with turned-in
# edges, and the lining you see through the windows. Doors, hood and trunk lid are groups of their own, so they really swing on their hinges.
# Colour zones (UV2.y): 0 body, 1 roof and pillars, 2 lower side. Depends on: car_kit.py, car_hull.py, car_model.py.
import numpy as np
from car_kit import *
from car_hull import Hull

GAP = 0.0055


def arch(s, y, r, squash=1.0, lean=0.0, flat=None):
    """Wheel opening in the side view: a circle, squashed or with a flat top."""
    a = np.linspace(-0.25 * np.pi, 1.25 * np.pi, 26)
    c = np.cos(a) * r
    v = np.sin(a) * r * squash
    if flat is not None:
        v = np.where(v > 0, r * squash * np.minimum(1, np.abs(np.sin(a)) ** flat), v)
        c = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** (flat if flat < 1 else 1 / flat) * r
    p = np.stack([s + c + lean * np.clip(v, 0, 1), y + v], 1)
    p = np.vstack([p, [s - r * 0.75, y - 1.0], [s + r * 0.75, y - 1.0]])
    g = Polygon(p)
    return g if g.is_valid else g.buffer(0)


class Body:
    def __init__(self, m, d):
        self.m, self.d = m, d
        self.h = Hull(d)
        self.lv = m.level
        self.near = m.level == 2
        self.step = [1.1, 0.40, d.get("step", 0.17)][m.level]
        self.fl = 0.016 if self.near else 0.0
        self.no = 0
        self.skins = {}   # chart -> what has been covered so far
        self.wells = []
        self.doors = {}   # name -> polygon
        self.wins = {}    # name -> (polygon, chart, group)
        h = self.h
        fr = [0.10, 0.24, 0.40, 0.56, 0.70, 0.82, 0.92] if self.near else ([0.3, 0.72] if self.lv == 1 else [0.55])
        fr = d.get("rows", fr) if self.near else fr
        rows = [lambda s, f=f: h.rocker(s) + (h.belt(s) - h.rocker(s)) * f for f in fr]
        if self.near:
            rows += [lambda s: h.belt(s) - 0.006, lambda s: h.belt(s) + 0.034, lambda s: h.belt(s) + 0.2, lambda s: h.belt(s) + 0.38]
        h.side.rows = rows
        self.arches = [arch(a["s"], a["y"], a["r"], a.get("squash", 1.0), a.get("lean", 0.0), a.get("flat")) for a in d["arches"]]
        self.arch_u = unary_union([a for a in self.arches if a.centroid.x < d.get("cab_end", 99)]) if self.arches else Polygon()

    # ---- painted skin with its rust map
    def paint(self, poly, ch, group="body", zone=0, both=True, flange=None, mat="paint", sill=False, panel_no=None, off=0.0, lod=0, step=None):
        fl = self.fl if flange is None else (flange if self.near else 0.0)
        if "stripes" in self.d and self.lv and ch in (self.h.hood, self.h.roof, self.h.deck) and mat == "paint":
            a, w = self.d["stripes"]
            bands = unary_union([sbox(-9, sg * a - w / 2, 99, sg * a + w / 2) for sg in (-1, 1)])
            rest = poly.difference(bands)
            poly = poly.intersection(bands)
            d2 = self.d.pop("stripes")
            self.paint(rest, ch, group, 0, both, 0.0, mat, sill, 0, off, lod, step)
            self.d["stripes"] = d2
            zone, panel_no = 1, 0
        self.skins.setdefault(id(ch), []).append(poly)
        for p in polys(poly):
            if p.area < 0.0004:
                continue
            self.no += 1
            no = (self.no % 28 + 1 if p.area > 0.16 else 0) if panel_no is None else panel_no
            m = panel(p, ch, step or self.step, off, 0.0, tol=0.0006 if self.near else (0.006 if self.lv else 0.03))
            if m is None:
                continue
            q = shapely.points(m[2])
            edge = shapely.distance(p.boundary, q)
            r = 0.75 * np.exp(-edge / 0.028)
            if ch is self.h.side:
                if not self.arch_u.is_empty:
                    r = np.maximum(r, np.exp(-shapely.distance(self.arch_u, q) / 0.10))
                if sill:
                    r = np.maximum(r, np.exp(-np.maximum(m[2][:, 1] - self.h.rocker(m[2][:, 0]), 0) / 0.11))
            self.m.add(m, mat, group, lod, uv2=(no, zone), rust=r, both=both)
            if fl:
                self.m.add(panel(p, ch, step or self.step, off, fl, flange_only=True), mat, group, 2, uv2=(no, zone), rust=0.85, both=both)

    def seams(self, region, ch, both=False, group="body"):
        """The bottom of the gaps between panels: rusty, 12 mm down, so a gap is a dark line and not a slit you see through."""
        if not self.near:
            return
        got = self.skins.get(id(ch), [])
        gap = region.difference(unary_union(got)) if got else region
        gap = gap.buffer(-0.0008).buffer(0.005, join_style=2)
        for p in polys(gap):
            if p.area / max(p.length, 0.01) < 0.045:
                self.m.add(panel(p, ch, 0.5, -0.012, tol=0.002, rows=[]), "paint", group, 2, uv2=(0, 0), rust=1.0, both=both)

    def strip(self, m, zone=0, group="body", both=False, rust=0.12, mat="paint", no=0):
        self.m.add(m, mat, group, uv2=(no, zone), rust=rust, both=both)

    # ---- side
    def side(self):
        d, h, m = self.d, self.h, self.m
        region = h.region_side()
        if not self.arch_u.is_empty:
            region = region.difference(self.arch_u)
        s = np.linspace(-0.2, h.L + 0.2, 60)
        belt = np.stack([s, h.belt(s)], 1)
        above = Polygon(np.vstack([belt, [[h.L + 0.2, 4], [-0.2, 4]]]))
        self.above, self.region = above, region
        fw = d.get("frame", 0.042)
        inner = region.buffer(-0.013)
        taken = []
        for dd in d.get("doors", []):
            p = Polygon(dd["f"] + dd["r"][::-1])
            p = p.intersection(inner)
            if not self.arch_u.is_empty:
                p = p.difference(self.arch_u.buffer(dd.get("arch_gap", 0.045)))
            if d.get("frameless"):
                p = p.intersection(Polygon(np.vstack([belt + [0, 0.004], [[h.L, -1], [0, -1]]])))
            p = max(polys(p), key=lambda q: q.area)
            p = p.buffer(-0.035, quad_segs=3).buffer(0.035, quad_segs=3)
            self.doors[dd["name"]] = p
            taken.append(p)
            if not d.get("frameless"):
                w = p.intersection(above.buffer(-0.02)).buffer(-(fw + 0.03)).buffer(0.03, quad_segs=3)
                for cut in dd.get("bars", []):  # vent window posts
                    w = w.difference(LineString(cut).buffer(0.011))
                for i, q in enumerate(sorted(polys(w), key=lambda q: q.bounds[0])):
                    self.wins["%s%d" % (dd["name"], i)] = (q, h.side, "door_" + dd["name"])
        for name, pts in d.get("side_glass", {}).items():
            r = 0.03
            w = Polygon(pts).intersection(region.buffer(-d.get("rail_w", 0.03))).intersection(above.buffer(-0.016))
            for t in taken:
                w = w.difference(t.buffer(0.03))
            w = w.buffer(-r).buffer(r, quad_segs=3)
            for i, q in enumerate(polys(w)):
                self.wins["%s%d" % (name, i)] = (q, h.side, "body")
        glass = unary_union([w[0] for w in self.wins.values() if w[1] is h.side]) if self.wins else Polygon()
        self.side_glass = glass
        opened = [k for k in self.doors if ("door_" + k + "l") in m.pose or ("door_" + k + "r") in m.pose]
        # body without the doors, cut along the seams
        body = region.difference(glass)
        if self.near:
            cuts = [LineString(c).buffer(GAP / 2) for c in d.get("seams", [])]
            body = body.difference(unary_union([t.buffer(GAP, quad_segs=2) for t in taken] + cuts))
        else:
            body = body.difference(unary_union([self.doors[k] for k in opened])) if opened else body
        self._zones(body, "body")
        for k, p in self.doors.items():
            if not self.near and k not in opened:
                continue
            g = "door_" + k + "l"
            self._zones(p.difference(glass), g, sill=True)
            self._door_inside(k, p, g, k in opened)
        shut = region.difference(glass).difference(unary_union([self.doors[k].buffer(0.008) for k in opened]) if opened else Polygon())
        self.seams(shut, h.side, True)
        # lining
        if self.near:
            c0, c1 = d["cabin"]
            y0 = d["floor"]
            low = lambda x: x.intersection(sbox(c0, y0, c1, 4)).difference(self.arch_u.buffer(0.02))
            li = low(region).difference(glass.buffer(0.012)).difference(unary_union([self.doors[k] for k in opened]) if opened else Polygon())
            m.add(panel(li, h.side, 0.34, -0.045, inside=True, rows=[lambda s: h.belt(s) - 0.02, lambda s: h.belt(s) - 0.3]), "dash", both=True, uv2=(0.3, 0.0))
            for w, ch, g in self.wins.values():
                if ch is h.side:
                    m.add(panel(w.buffer(0.012, quad_segs=1).difference(w), ch, 0.4, 0.003, 0.03, tol=0.0016), d.get("glass_trim", "rubber"), g + ("l" if g != "body" else ""), both=True)
        for name, (w, ch, g) in self.wins.items():
            if ch is h.side:
                self.glass(name, w, ch, g + ("l" if g != "body" else ""), both=True)
        # wheel wells
        for a in self.arches:
            if a.centroid.x < d.get("cab_end", 99):
                self._well(a)

    def _zones(self, poly, g, sill=True):
        """Above the belt = roof colour, under the lower moulding = zone 2."""
        a = poly.intersection(self.above)
        b = poly.difference(self.above)
        self.paint(a, self.h.side, g, 1, sill=sill)
        if "lower" in self.d and self.lv:
            f = crv(self.d["lower"])
            s = np.linspace(-0.2, self.h.L + 0.2, 40)
            lo = Polygon(np.vstack([np.stack([s, f(s)], 1), [[self.h.L + 0.2, -1], [-0.2, -1]]]))
            self.paint(b.intersection(lo), self.h.side, g, 2, sill=sill)
            b = b.difference(lo)
        self.paint(b, self.h.side, g, 0, sill=sill)

    def _door_inside(self, k, p, g, opened):
        """Inner side of a door: turned edge 5 cm deep, trim card with arm rest and crank; the opening gets its jamb and sill."""
        h, m = self.h, self.m
        glass = self.side_glass
        q = p.buffer(-0.012)
        if not self.near:
            m.add(panel(q.difference(glass), h.side, self.step, -0.03, inside=True, tol=0.006), "dash", g, both=True, uv2=(0.3, 0.0))
            if opened:
                m.add(panel(p.difference(glass) if not self.d.get("frameless") else p, h.side, self.step, -0.12, tol=0.006), "dark_glass", "body", 1, both=True)
            return
        m.add(panel(p, h.side, self.step, 0.0, 0.05, flange_only=True), "paint", g, both=True, uv2=(k_no(k), 0), rust=0.8)
        m.add(panel(q.difference(glass), h.side, 0.3, -0.05, inside=True), "dash", g, both=True, uv2=(0.3, 0.0))
        c = q.centroid
        s0, _, s1, _ = q.bounds
        b = float(h.belt(np.array([c.x]))[0])
        z = h.L / 2 - (s0 + s1) / 2
        x = float(h.S(np.array([c.x]), np.array([b - 0.2]))[0])
        w = (s1 - s0) * 0.5
        m.add(K.box((x - 0.085, b - 0.20, z - 0.05), (0.07, 0.05, w), 0.0, bevel=0.012), "seat", g, both=True)  # arm rest
        m.add(K.box((x - 0.062, b - 0.08, z), (0.03, 0.10, w * 1.7), 0.0, bevel=0.01), "seat", g, both=True)
        m.add(K.cyl((x - 0.06, b - 0.27, z + w * 0.35), (x - 0.095, b - 0.27, z + w * 0.35), 0.022, 6), "trim", g, both=True)
        m.add(K.tube(np.array([(x - 0.09, b - 0.27, z + w * 0.35), (x - 0.10, b - 0.31, z + w * 0.24)]), 0.007, 4), "chrome", g, both=True)
        ap = p.buffer(GAP)
        # the opening's jamb looks to the middle of the opening
        ring = panel(Polygon(np.asarray(ap.buffer(0.2).exterior.coords), [np.asarray(ap.exterior.coords)]), h.side, self.step, -0.012, 0.10, flange_only=True)
        if ring is not None and opened:
            P = ring[0]
            keep = self._inner_ring(ring, ap)
            m.add(keep, "paint", "body", both=True, uv2=(3, 0), rust=0.7)

    def _inner_ring(self, ring, ap):
        P, F, T, N = ring
        q = np.stack([self.h.L / 2 - P[:, 2], P[:, 1]], 1)
        near = shapely.distance(ap.exterior, shapely.points(q)) < 0.05
        return P, F[near[F].all(1)], T, None

    def _well(self, a):
        h = self.h
        c = np.asarray(a.exterior.coords)[:26]
        y0 = h.rocker(c[:, 0]) - 0.02
        c = c[c[:, 1] > y0]
        if len(c) < 4:
            return
        if not self.near:
            c = c[::4 if self.lv else 8]
        depth = self.d.get("well", 0.30)
        o = h.side.at(c, -0.012)
        i = o.copy()
        i[:, 0] = np.minimum(o[:, 0] - depth, o[:, 0].max() - depth)
        mid = o.mean(0)
        inward = np.stack([0 * c[:, 0], mid[1] - 0.15 - o[:, 1], mid[2] - o[:, 2]], 1)
        self.m.add(strip([o, i], out=np.stack([inward, inward])), "under", both=True, lod=1)
        cen = i.mean(0)
        P = np.vstack([i, cen[None]])
        n = len(i)
        F = np.stack([np.arange(n - 1), np.arange(1, n), np.full(n - 1, n)], 1)
        F = np.vstack([F, [[n - 1, 0, n]]])
        self.m.add((P, orient(P, F, np.tile([1.0, 0, 0], (n + 1, 1))), np.zeros((n + 1, 2)), None), "under", both=True)

    # ---- glass
    def glass(self, name, poly, ch, group="body", both=False, off=-0.012):
        """UV = place in the pane (-1..1), UV2 = (number of the pane, how long it is against its height)."""
        lo_u, lo_v, hi_u, hi_v = poly.bounds
        m = panel(poly.buffer(0.004), ch, 0.30 if self.near else max(self.step, 0.45), off, tol=0.002 if self.near else 0.01)
        if m is None:
            return
        U = (m[2] - [(lo_u + hi_u) / 2, (lo_v + hi_v) / 2]) / [(hi_u - lo_u) / 2, (hi_v - lo_v) / 2]
        no = sum(ord(c) * (i + 3) for i, c in enumerate(name)) % 40
        asp = (hi_u - lo_u) / max(hi_v - lo_v, 0.01)
        mat = "glass" if self.near else "dark_glass"
        put = lambda mm, g, n: self.m.add((mm[0], mm[1], U, mm[3]), mat, g, uv2=(n, asp))
        put(m, group, no)
        if both:
            put(mirror(m), group[:-1] + "r" if group != "body" else group, no + 1)

    # ---- front, top, back
    def nose(self, holes=(), lip=False, bottom=None):
        h, d = self.h, self.d
        g = h.region_cross("hood_front", None, "fc", d_up=h.r["nose"])
        self.nose_region = g
        cut = unary_union(list(holes)) if holes else Polygon()
        if self.near:
            cut = unary_union([cut] + [LineString(c).buffer(GAP / 2) for c in d.get("nose_seams", [])])
        self.paint(g.difference(cut), h.nose, "body", 0, both=False)
        self.seams(g.difference(unary_union(list(holes)) if holes else Polygon()), h.nose)
        e = [4, 2, 1][self.lv]
        self.strip(h.edge_strip(["fc"], self._sg(), e), both=True, rust=0.25)
        self.strip(h.cross_strip("hood_front", h.nose, h.hood, h.r["nose"], h.r["nose"], self._sg(), [4, 3, 1][self.lv]), group="hood" if lip else "body", no=1)
        self.strip(h.corner("fc", -1, "fender", 0, "hood_front", h.nose, h.hood, 0, 0, 1, self._sg()), both=True, rust=0.2)

    def _sg(self):
        return [1, 1, self.d.get("segs", 3)][self.lv]

    def _wedge(self, k1, k2):
        h = self.h
        r = []
        for k, i in ((k1, -1), (k2, 0)):
            a, b = h.trim[k][0][i][None], h.trim[k][1][i][None]
            e = h.E[k][i]
            ch = getattr(h, h.CH[k])
            r.append((h.side.at(a), h.side.normal(a), np.array([[e[1], e[2], h.L / 2 - e[0]]]), ch.at(b), ch.normal(b)))
        return fillet(*[np.vstack([r[0][i], r[1][i]]) for i in range(5)], segs=self._sg())

    def front_top(self, cowl_mat="paint", hood_front=0.0, scoop=None):
        """Hood, fender tops, cowl, windscreen."""
        h, d = self.h, self.d
        cw = d.get("cowl", 0.12)
        rn = h.r["nose"]
        full = h.region_top("hood_front", "wind_base", ["fender"], rn, 0.0)
        reg = h.region_top("hood_front", "wind_base", ["fender"], rn, cw)
        hi = d.get("hood_in", 0.03)
        hood = reg.buffer(-hi).buffer(-0.02).buffer(0.02)
        if d.get("hood_open_front", True):  # the hood runs to the front edge
            x0, y0, x1, y1 = reg.bounds
            f = reg.intersection(sbox(x0, -hood.bounds[3], x0 + 0.5, hood.bounds[3])).buffer(0)
            hood = unary_union([hood, f.intersection(sbox(x0, -9, hood.centroid.x, 9))])
        hood = max(polys(hood), key=lambda p: p.area)
        self.hood_poly = hood
        extra = [LineString(c).buffer(GAP / 2) for c in d.get("hood_seams", [])] if self.near else []
        if self.near or "hood" in self.m.pose:
            self.paint(hood.difference(unary_union(extra)) if extra else hood, h.hood, "hood", 0, both=False)
            self.paint(reg.difference(hood.buffer(GAP, join_style=2)), h.hood, "body", 0, both=False)
        else:
            self.paint(reg, h.hood, "body", 0, both=False)
        self.paint(full.difference(reg.buffer(0.003)), h.hood, "body", 0, both=False, mat=cowl_mat)
        if "hood" not in self.m.pose:
            self.seams(full, h.hood)
        self.strip(h.edge_strip(["fender"], self._sg(), [5, 3, 1][self.lv]), both=True)
        self.strip(self._wedge("fender", "a"), 1, both=True)
        self.strip(h.edge_strip(["a"], self._sg(), [4, 3, 1][self.lv]), 1, both=True)
        g = h.region_cross("roof_front", h.X["wind_base"], "a", d_up=h.r["pillar"])
        fw = d.get("wind_frame", 0.028)
        win = g.buffer(-(fw + 0.05)).buffer(0.05, quad_segs=3)
        self.paint(g.difference(win), h.wind, "body", 1, both=False)
        self._pane("wind", win, h.wind)
        if self.near and "hood" in self.m.pose:
            self._hood_inside(hood)

    def _pane(self, name, win, ch, group="body"):
        if self.near:
            self.m.add(panel(win.buffer(0.014, quad_segs=1).difference(win.buffer(-0.004)), ch, 0.3, 0.004, 0.03, tol=0.0016), self.d.get("glass_trim", "rubber"), group)
        self.wins[name] = (win, ch, group)
        self.glass(name, win, ch, group)

    def _hood_inside(self, hood):
        h = self.h
        q = hood.buffer(-0.035)
        self.m.add(panel(q, h.hood, 0.3, -0.012, inside=True), "paint", "hood", uv2=(4, 0), rust=0.35)
        a, b, c, e = q.bounds
        w = Polygon()
        for i in range(2):  # stiffening ribs
            s0 = a + 0.10 + i * (c - a - 0.1) / 2
            s1 = a + (i + 1) * (c - a - 0.1) / 2
            for sg in (-1, 1):
                w = w.union(rect(s0, s1, sg * 0.07, sg * (e - 0.14), 0.05))
        self.m.add(panel(q.buffer(-0.075).difference(w), h.hood, 0.3, -0.035, 0.022, inside=True), "paint", "hood", uv2=(4, 0), rust=0.5)

    def top(self, name="roof"):
        h = self.h
        rp = h.r["pillar"]
        g = h.region_top("roof_front", "roof_back", ["rail"], rp, rp)
        self.roof_poly = g
        self.paint(g, h.roof, "body", 1, both=False, flange=0)
        e = [4, 2, 1][self.lv]
        self.strip(h.edge_strip(["rail"], self._sg(), e), 1, both=True)
        c = [4, 3, 1][self.lv]
        self.strip(h.cross_strip("roof_front", h.wind, h.roof, rp, rp, self._sg(), c), 1)
        self.strip(h.cross_strip("roof_back", h.back, h.roof, rp, rp, self._sg(), c, -1), 1)
        self.strip(h.corner("a", -1, "rail", 0, "roof_front", h.wind, h.roof, 0, 0, 1, self._sg()), 1, both=True)
        self.strip(h.corner("c", 0, "rail", -1, "roof_back", h.back, h.roof, 0, 0, -1, self._sg()), 1, both=True)
        if self.near:
            self.m.add(panel(g.buffer(-0.02), h.roof, 0.5, -0.04, inside=True), "seat", uv2=(0.7, 1.0))

    def rear_glass(self):
        """Back window and pillars of a car with a trunk."""
        h, d = self.h, self.d
        self.strip(h.edge_strip(["c"], self._sg(), [4, 3, 1][self.lv]), 1, both=True)
        self.strip(self._wedge("c", "deck"), 1, both=True)
        g = h.region_cross("roof_back", h.X["back_base"], "c", d_up=h.r["pillar"])
        fw = d.get("back_frame", 0.05)
        win = g.buffer(-(fw + 0.06)).buffer(0.06, quad_segs=3)
        self.paint(g.difference(win), h.back, "body", 1, both=False)
        self._pane("back", win, h.back)

    def deck(self, lid=None, holes=(), shelf=0.06):
        """Trunk lid (its face reaches down the back: lid = outline in x, y) and the back of the car."""
        h, d = self.h, self.d
        rt = h.r["tail"]
        full = h.region_top("back_base", "deck_back", ["deck"], 0.0, rt)
        reg = h.region_top("back_base", "deck_back", ["deck"], shelf, rt)
        hi = d.get("lid_in", 0.05)
        top = reg.buffer(-hi)
        w = top.bounds[3]
        x1 = reg.bounds[2]
        top = max(polys(unary_union([top, reg.intersection(sbox(reg.centroid.x, -w, x1 + 1, w))])), key=lambda p: p.area)
        opened = "trunk" in self.m.pose
        split = self.near or opened
        if split:
            self.paint(top, h.deck, "trunk", 0, both=False)
            self.paint(full.difference(top.buffer(GAP, join_style=2)), h.deck, "body", 0, both=False)
        else:
            self.paint(full, h.deck, "body", 0, both=False)
        self.lid_poly = top
        if not opened:
            self.seams(full, h.deck)
        self.strip(h.edge_strip(["deck"], self._sg(), [4, 3, 1][self.lv]), both=True)
        c = [4, 3, 1][self.lv]
        X = h.X["deck_back"]
        if split:
            keep = np.abs(X[:, 1]) <= w + 0.02
            i = np.flatnonzero(keep)
            h.X["_lid"], h.X["_l"], h.X["_r"] = X[i], X[:i[0] + 1], X[i[-1]:]
            self.strip(h.cross_strip("_lid", h.tail, h.deck, rt, rt, self._sg(), c, -1), group="trunk")
            for k in ("_l", "_r"):
                if len(h.X[k]) > 1:
                    self.strip(h.cross_strip(k, h.tail, h.deck, rt, rt, self._sg(), 1, -1))
        else:
            self.strip(h.cross_strip("deck_back", h.tail, h.deck, rt, rt, self._sg(), c, -1))
        self.strip(h.corner("rc", 0, "deck", -1, "deck_back", h.tail, h.deck, 0, 0, -1, self._sg()), both=True, rust=0.2)
        self.strip(h.edge_strip(["rc"], self._sg(), [4, 2, 1][self.lv]), both=True, rust=0.25)
        g = h.region_cross("deck_back", None, "rc", d_up=rt)
        self.tail_region = g
        cut = unary_union(list(holes)) if holes else Polygon()
        face = Polygon()
        if lid is not None:
            face = lid.intersection(g)
            if not split:
                self.paint(g.difference(cut), h.tail, "body", 0, both=False)
                return
            self.paint(face.difference(cut), h.tail, "trunk", 0, both=False)
        self.lid_face = face
        self.paint(g.difference(cut).difference(face.buffer(GAP, join_style=2) if not face.is_empty else face), h.tail, "body", 0, both=False)
        if not opened:
            self.seams(g.difference(cut), h.tail)
        if self.near and opened:
            q = top.buffer(-0.015)
            self.m.add(panel(q, h.deck, 0.3, -0.014, inside=True), "paint", "trunk", uv2=(5, 0), rust=0.4)
            ribs = q.buffer(-0.07).difference(unary_union([rect(q.bounds[0] + 0.12, q.bounds[2] - 0.1, sg * 0.06, sg * (w - 0.2), 0.05) for sg in (-1, 1)]))
            self.m.add(panel(ribs, h.deck, 0.3, -0.035, 0.02, inside=True), "paint", "trunk", uv2=(5, 0), rust=0.5)
            if not face.is_empty:
                self.m.add(panel(face.buffer(-0.01), h.tail, 0.3, -0.02, inside=True), "paint", "trunk", uv2=(5, 0), rust=0.5)

    def bed(self, floor=0.72, front=None, gate_open=False, wheel_box=(0.30, 0.22), rail_in=0.055, lines=True):
        """Pickup bed: rails, inner walls with wheel boxes, floor, tailgate (group tailgate)."""
        h, d, m = self.h, self.d, self.m
        L = h.L
        self.strip(h.edge_strip(["c"], self._sg(), [4, 3, 1][self.lv]), 1, both=True)
        s0 = front if front is not None else float(h.c0["s"][0]) + 0.05
        e = h.E["deck"]
        e = np.vstack([[s0, float(h.S(np.array([s0]), h.belt(np.array([s0])))[0]), float(h.belt(np.array([s0]))[0])], e[e[:, 0] > s0 + 0.02]])
        rs = h.r["shoulder"]
        q = e[:, [0, 2]] - [0, rs]
        A, Na = h.side.at(q), h.side.normal(q)
        C = np.stack([e[:, 1], e[:, 2], L / 2 - e[:, 0]], 1)
        B = C - [rs, 0, 0]
        self.strip(fillet(A, Na, C, B, np.tile([0, 1.0, 0], (len(e), 1)), self._sg()), both=True, rust=0.5)
        In = C - [rail_in + rs, 0, 0]
        Lo = In.copy()
        Lo[:, 1] = floor
        m.add(strip([B, In], out=(0, 1, 0)), "paint", both=True, uv2=(0, 0), rust=0.5)
        m.add(strip([In, Lo], out=(-1, 0, 0)), "paint", both=True, uv2=(0, 0), rust=0.6, lod=0)
        x = float(In[:, 0].min())
        z0, z1 = L / 2 - s0, -L / 2 + 0.07
        fl = np.array([[[x, floor, z0], [-x, floor, z0]], [[x, floor, z1], [-x, floor, z1]]])
        m.add(strip(fl, out=(0, 1, 0)), d.get("bed_mat", "under"), rust=0.8, cull=False)
        n = 9 if self.near else 0
        for i in range(n):  # pressed ribs
            xx = -x + 2 * x * (i + 0.5) / n
            m.add(K.box((xx, floor + 0.006, (z0 + z1) / 2), (0.07, 0.012, z0 - z1), 0.0, bevel=0.0), d.get("bed_mat", "under"), rust=0.9)
        top = float(e[0, 2])
        xo = float(e[0, 1]) - 0.01
        m.add(K.box((0, (floor + top) / 2 - 0.02, z0 - 0.02), (2 * xo, top - floor + 0.04, 0.04), 0.0), "paint", uv2=(0, 0), rust=0.5)
        for a in d["arches"][1:2]:
            if self.lv:
                m.add(K.box((x - wheel_box[1] / 2, floor + wheel_box[0] / 2, L / 2 - a["s"]), (wheel_box[1], wheel_box[0], a["r"] * 2 + 0.05), 0.05), "paint", both=True, uv2=(0, 0), rust=0.7)
        # back
        g = h.region_cross("deck_back", None, "rc", d_up=0.0)
        self.tail_region = g
        self.strip(h.edge_strip(["rc"], self._sg(), [4, 2, 1][self.lv]), both=True, rust=0.25)
        gw = d.get("gate_hw", x + 0.01)
        gate = rect(-gw, gw, d["gate_y"], top - 0.004, 0.01)
        cut = d.get("tail_cut", Polygon())
        self.paint(g.difference(gate.buffer(GAP)).difference(cut), h.tail, "body", 0, both=False)
        self.paint(gate, h.tail, "tailgate", 0, both=False, panel_no=9)
        P = h.tail.at([(0, top)])[0]
        yy = (d["gate_y"] + top) / 2
        m.add(K.box((0, yy, P[2] + 0.032), (2 * gw, top - d["gate_y"] - 0.002, 0.045), 0.0), "paint", "tailgate", uv2=(9, 0), rust=0.7)

    def hatch(self, gate, win, holes=(), group="trunk"):
        """Upright back of a wagon, van, hatchback: gate and window outlines in (x, y)."""
        h, d = self.h, self.d
        self.strip(h.edge_strip(["c"], self._sg(), [7, 3, 1][self.lv]), 0, both=True)
        g = h.region_cross("roof_back", None, "c", d_up=h.r["pillar"])
        self.tail_region = g
        cut = unary_union(list(holes)) if holes else Polygon()
        gates = [q.intersection(g) for q in (gate if isinstance(gate, list) else [gate])]
        wins = win if isinstance(win, list) else [win]
        wu = unary_union([w for w in wins if w is not None]) if any(w is not None for w in wins) else Polygon()
        gs = group if isinstance(group, list) else [group] * max(len(gates), len(wins))
        opened = gs[0] in self.m.pose
        if self.near or opened:
            for q, g1 in zip(gates, gs):
                self.paint(q.difference(cut).difference(wu), h.tail, g1, 0, both=False)
            self.paint(g.difference(cut).difference(unary_union([q.buffer(GAP, join_style=2) for q in gates])), h.tail, "body", 0, both=False)
        else:
            self.paint(g.difference(cut).difference(wu), h.tail, "body", 0, both=False)
        if self.near and not opened:
            self.seams(g.difference(cut).difference(wu), h.tail)
        for i, w in enumerate(wins):
            if w is not None:
                self._pane("back%d" % i, w, h.tail, gs[i] if any(q.contains(w.centroid) for q in gates) else "body")
        if self.near:
            for q, g1 in zip(gates, gs):
                self.m.add(panel(q.buffer(-0.02).difference(wu.buffer(0.01)), h.tail, 0.35, -0.045, inside=True), "dash", g1, uv2=(0.3, 0.0))
                if opened:
                    self.m.add(panel(q, h.tail, 0.35, 0.0, 0.05, flange_only=True), "paint", g1, uv2=(6, 0), rust=0.6)


def k_no(k):
    return {"f": 11, "r": 12}.get(k[0], 13)
