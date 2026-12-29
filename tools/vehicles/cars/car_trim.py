# car_trim.py (D-225) - everything screwed onto a car body: wheels, bumpers, lamps with lenses, grilles, mouldings, handles, mirrors, wipers, plates, lettering, aerial.
# Depends on: car_kit.py; b = car_body.Body.
import numpy as np
from car_kit import *


def dish_lathe(prof, c, ax, segs, hint=None):
    """Open turned dish whose shown side looks along ax."""
    m = K.lathe(prof, c, ax, segs, hint)
    P, F = m[0], m[1]
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    return (P, F if (n @ ax).sum() > 0 else F[:, ::-1], m[2])


# ---- wheels -------------------------------------------------------------------------------------------------------------------------------------------------
def wheel(m, group, c, R, w, rim_r, style="steel", side=1, tread="road", dish=0.0, segs=26):
    """Tyre with shoulders and side wall, rim and cover. c = centre, side = +1 left. UV of the tyre: metres round / across; UV2.x = radius share, UV2.y = tread pattern."""
    c = np.asarray(c, float)
    ax = V(side, 0, 0)
    segs = [23, 26, segs][m.level]
    h = R - rim_r
    hw = w / 2
    near = m.level == 2
    if near:
        pr = [(-hw * 0.72, rim_r - 0.012), (-hw * 0.96, rim_r + h * 0.25), (-hw * 1.02, rim_r + h * 0.55), (-hw * 0.92, R - h * 0.12), (-hw * 0.78, R - 0.004), (0, R),
              (hw * 0.78, R - 0.004), (hw * 0.92, R - h * 0.12), (hw * 1.02, rim_r + h * 0.55), (hw * 0.96, rim_r + h * 0.25), (hw * 0.72, rim_r - 0.012)]
    elif m.level == 1:
        pr = [(-hw, rim_r), (-hw, R - h * 0.15), (-hw * 0.8, R), (hw * 0.8, R), (hw, R - h * 0.15), (hw, rim_r)]
    else:
        pr = [(-hw, rim_r), (-hw, R), (hw, R), (hw, rim_r)]
    t = K.lathe(pr, c, ax, segs, hint=V(0, 1, 0))
    P = t[0]
    rel = P - c
    rad = np.hypot(rel[:, 1], rel[:, 2])
    ang = np.arctan2(rel[:, 2], rel[:, 1])
    uv = np.stack([t[2][:, 0] * 2 * np.pi * R, rel[:, 0]], 1)
    kind = {"road": 0.0, "snow": 1.0, "truck": 2.0}.get(tread, 0.0)
    m.add((P, t[1], uv, None), "tyre", group, uv2=np.stack([rad / R, np.full(len(P), kind)], 1), angle=50, cull=near)
    out = hw * (0.62 - dish)
    if m.level == 0:
        m.add(dish_lathe([(out * 0.5, 0), (out * 0.5, rim_r + 0.01)], c, ax, segs), "rim" if style != "chrome" else "chrome", group, small=False)
        return
    at = lambda x: c + ax * x
    r = rim_r
    lip = [(hw * 0.70, r - 0.014), (hw * 0.80, r + 0.006), (hw * 0.80, r - 0.006), (hw * 0.55, r - 0.022), (out * 0.55, r - 0.032)]
    if style == "steel" or style == "dogdish" or style == "chrome" or style == "truck":
        mat = {"steel": "rim", "dogdish": "rim", "chrome": "chrome", "truck": "rim"}[style]
        x0 = out * 0.55
        face = lip + [(x0 + 0.004, r * 0.86), (x0 + 0.030, r * 0.70), (x0 + 0.018, r * 0.52), (x0 + 0.036, r * 0.40), (x0 + 0.040, r * 0.26), (x0 + 0.034, 0)]
        if m.level == 1:
            face = [lip[0], lip[1], lip[4], face[7], (x0 + 0.03, 0)]
        m.add(dish_lathe(face, c, ax, segs), mat, group, rust=0.5, angle=50)
        if near:
            n = 8 if style != "truck" else 10
            for i in range(n):  # hand holes
                a = 2 * np.pi * i / n
                q = at(x0 + 0.012) + V(0, np.cos(a), np.sin(a)) * r * 0.80
                m.add(K.cyl(q, q + ax * 0.006, r * 0.055, 6), "rubber", group, cull=False)
            for i in range(5 if style != "truck" else 8):
                a = 2 * np.pi * i / (5 if style != "truck" else 8)
                q = at(x0 + 0.026) + V(0, np.cos(a), np.sin(a)) * r * 0.33
                m.add(K.cyl(q, q + ax * 0.018, 0.011, 6), "steel", group)
            if style in ("dogdish", "chrome"):
                m.add(dish_lathe([(x0 + 0.03, r * 0.50), (x0 + 0.055, r * 0.47), (x0 + 0.072, r * 0.25), (x0 + 0.076, 0)], c, ax, 18), "chrome", group, angle=60)
            if style == "truck":
                m.add(K.cyl(at(x0 + 0.02), at(x0 + 0.10), r * 0.24, 12, bevel=0.01), "steel", group)
    elif m.level == 1:
        m.add(dish_lathe([(hw * 0.8, r), (out * 0.6, r * 0.8), (out * 0.8, 0)], c, ax, segs), {"chrome": "chrome", "cover": "chrome"}.get(style, "alloy"), group, angle=50)
    elif style == "cover":  # full wheel cover with fins
        x0 = out * 0.75
        m.add(dish_lathe([lip[0], lip[1], (hw * 0.78, r * 0.93), (x0 + 0.012, r * 0.86), (x0 + 0.004, r * 0.55), (x0 + 0.028, r * 0.42), (x0 + 0.034, 0)], c, ax, segs), "chrome", group, angle=50)
        if near:
            n = 16
            for i in range(n):
                a = 2 * np.pi * (i + 0.5) / n
                d = V(0, np.cos(a), np.sin(a))
                q = at(x0 + 0.012) + d * r * 0.70
                e = np.cross(ax, d) * 0.011
                f = d * r * 0.14
                m.add(strip([[q - f - e, q - f + ax * 0.012, q - f + e], [q + f - e, q + f + ax * 0.012, q + f + e]], out=ax), "steel", group, small=False)
    else:  # cast alloy: number of spokes in the style name
        n = {"alloy5": 5, "alloy6": 6, "alloy10": 10}.get(style, 5)
        x0 = out * 0.85
        m.add(dish_lathe([lip[0], lip[1], (hw * 0.74, r * 0.95), (hw * 0.35, r * 0.90), (-hw * 0.2, r * 0.86), (-hw * 0.25, 0)], c, ax, segs), "alloy" if near else "rim", group, angle=50)
        if near:
            m.add(dish_lathe([(-hw * 0.18, r * 0.62), (-hw * 0.12, r * 0.62), (-hw * 0.12, r * 0.1)], c, ax, 18), "steel", group, rust=0.9)  # brake disc
        wd = r * {5: 0.30, 6: 0.24, 10: 0.13}[n]
        for i in range(n):
            a = 2 * np.pi * i / n
            d, e = V(0, np.cos(a), np.sin(a)), V(0, -np.sin(a), np.cos(a))
            rows = []
            for f, ww, xx in ((0.16, 0.85, 0.0), (0.45, 0.72, 0.008), (0.75, 0.85, 0.0), (0.94, 1.35, -0.010)):
                q = at(x0 + xx) + d * r * f
                rows.append([q - e * wd * ww / 2 - ax * 0.03, q - e * wd * ww * 0.36, q + e * wd * ww * 0.36, q + e * wd * ww / 2 - ax * 0.03])
            m.add(strip(rows, out=ax), "alloy", group, angle=30, small=False)
        m.add(dish_lathe([(x0 - 0.02, r * 0.26), (x0 + 0.006, r * 0.24), (x0 + 0.010, r * 0.12), (x0 + 0.018, r * 0.11), (x0 + 0.018, 0)], c, ax, 14), "alloy", group, angle=50)


def axle_set(b, style="steel", tread="road", segs=26, gone=(), flat=(), steer=0.0, dish=0.0):
    """The four wheels of a car. gone = names whose wheel is missing (a bare drum stays)."""
    d, m = b.d, b.m
    w = d["wheel"]
    for i, a in enumerate(d["arches"][:2]):
        for side, sn in ((1, "l"), (-1, "r")):
            n = "wheel_" + "fr"[i] + sn
            c = V(side * a.get("track", w["track"]), a.get("wy", w["R"]), b.h.L / 2 - a["s"])
            if n in gone:
                if m.level == 2:
                    m.add(K.lathe([(-0.06, w["rim"] * 0.6), (0.02, w["rim"] * 0.62), (0.03, w["rim"] * 0.3), (0.06, w["rim"] * 0.28), (0.07, 0)], c, V(side, 0, 0), 18), "steel", "hub", rust=1.0)
                    for k in range(5):
                        q = c + V(0, np.cos(k * 1.2566), np.sin(k * 1.2566)) * w["rim"] * 0.2
                        m.add(K.cyl(q, q + V(side * 0.06, 0, 0), 0.007, 5), "steel", "hub")
                continue
            wheel(m, n, c, w["R"], w["w"], w["rim"], style, side, tread, dish, segs=segs)
            if steer and i == 0:
                m.pose.setdefault(n, []).append((V(0, 1, 0), steer, c))


# ---- strips round the body ----------------------------------------------------------------------------------------------------------------------------------
def round_path(b, y, off, wrap, rear=False, n=22, xe=None, smooth=0.10):
    """Path at height y round the front (or back) of the car, `off` in front of it, going back `wrap` m along the sides."""
    h = b.h
    face = h.tail if rear else h.nose
    e = h.E["c" if (rear and h.two_box) else ("rc" if rear else "fc")]
    e = e[np.argsort(e[:, 2])]
    xc = float(np.interp(y, e[:, 2], e[:, 1]))
    sc = float(np.interp(y, e[:, 2], e[:, 0]))
    x = np.linspace(-xc, xc, 13)
    P = face.at(np.stack([x, np.full(13, y)], 1))
    P[:, 1] = y
    s = sc + (-1 if rear else 1) * np.linspace(0.02, max(wrap, 0.03), 5)
    Q = h.side.at(np.stack([s, np.full(5, y)], 1))
    Ps = Q[:, [0, 2]]
    pts = np.vstack([(Ps * [-1, 1])[::-1], P[:, [0, 2]], Ps])
    line = LineString(pts)
    o = line.buffer(off + 0.10, quad_segs=6).buffer(-0.10, quad_segs=6) if smooth else line.buffer(off, quad_segs=6)
    # outer side of the buffer, cut at the ends
    ring = np.asarray(o.exterior.coords)[:-1]
    zmid = Ps[-1][1]
    keep = ring[:, 1] < zmid if rear else ring[:, 1] > zmid
    far = np.abs(ring[:, 0]) < 0
    d = shapely.distance(line, shapely.points(ring))
    ok = keep & (d > off * 0.85)
    # keep only points outside the body
    body = Polygon(pts) if len(pts) > 3 else None
    ok &= ~shapely.contains_xy(body, ring[:, 0], ring[:, 1])
    q = ring[ok]
    ang = np.arctan2(q[:, 0], (q[:, 1] - zmid) * (-1 if rear else 1))
    q = q[np.argsort(ang)]
    q3 = np.column_stack([q[:, 0], np.full(len(q), y), q[:, 1]])
    q3 = K.curve(q3[:: max(1, len(q3) // 24)], n)
    return q3[::-1] if rear else q3


def bumper(b, y, prof, off=0.05, wrap=0.35, rear=False, mat="chrome", n=17, group="body", lod=0, arc=0.0):
    """Blade / rubber bumper: prof = outline (out, up) pushed along the path."""
    lv = b.m.level
    p = round_path(b, y, off, wrap, rear, [4, 8, n][lv])
    if arc:
        p[:, 1] += arc * (1 - (np.abs(p[:, 0]) / np.abs(p[:, 0]).max()) ** 2)
    pr = np.asarray(prof, float)
    if lv < 2:
        x1, y0, y1 = pr[:, 0].max(), pr[:, 1].min(), pr[:, 1].max()
        pr = np.array([(-0.012, y0), (x1, y0 * 0.7 + y1 * 0.3), (x1, y0 * 0.3 + y1 * 0.7), (-0.012, y1)])
    b.m.add(sweep(p, pr), mat, group, lod, rust=0.35, angle=45)
    return p


def blade(h, t, dish=0.35, lip=0.012):
    """Pressed chrome blade: height h, thickness t, a hollow back."""
    a = np.array([-1, -0.86, -0.45, 0, 0.45, 0.86, 1])
    out = np.stack([t * (1 - np.abs(a) ** 2.6), a * h / 2], 1)
    back = np.array([[-0.012, h / 2 - 0.004], [t * 0.6, 0.0], [-0.012, -h / 2 + 0.004]])
    return np.vstack([out, back])


def slab(h, t, r=0.015):
    return K.outline([(-0.02, -h / 2), (t, -h / 2, r), (t, h / 2, r), (-0.02, h / 2)], 0.0, 3)


def moulding(b, y, s0, s1, w=0.03, t=0.012, mat="chrome", seams=(), gap=0.008, lod=2):
    """Strip along the side at height y (number or curve), cut at the seams (list of s) and handed to the door groups."""
    f = crv(y)
    cuts = [s0] + sorted(s for s in seams if s0 < s < s1) + [s1]
    pr = np.array([(-0.004, -w / 2), (t * 0.75, -w * 0.42), (t, 0), (t * 0.75, w * 0.42), (-0.004, w / 2)])
    for a, c in zip(cuts[:-1], cuts[1:]):
        if c - a < 0.03:
            continue
        s = np.linspace(a + gap / 2, c - gap / 2, max(2, int((c - a) / 0.25 * (1 if b.m.level == 2 else 0.4)) + 2))
        P = b.h.side.at(np.stack([s, f(s)], 1))
        # along +s the outside (+x) is to the left of the way back: sweep's side = way x up
        g = "body"
        for k, p in b.doors.items():
            if p.contains(Point((a + c) / 2, float(f((a + c) / 2)))):
                g = "door_" + k + "l"
        m = sweep(P, pr)
        if (m[0][:, 0].max() - P[:, 0].max()) < t * 0.4:
            m = sweep(P, pr * [-1, 1])
        b.m.add(m, mat, g, lod, both=True, rust=0.3, angle=50, cast=False)


def lip(b, a, t=0.012, mat="paint"):
    """Rolled edge round a wheel opening."""
    c = np.asarray(a.exterior.coords)[:26]
    c = c[c[:, 1] > b.h.rocker(c[:, 0]) + 0.005]
    if len(c) < 5 or b.m.level < 2:
        return
    P = b.h.side.at(c, 0.0)
    b.m.add(K.tube(P, t / 2, 5), mat, "body", both=True, rust=1.0, uv2=(0, 0), cast=False)


# ---- lamps, grilles ------------------------------------------------------------------------------------------------------------------------------------------
def lens(b, face, poly, mat, off=-0.004, group="body", both=False, bulge=0.0, bezel=None, bw=0.012, bout=0.006, lod=0, ribs=0):
    """A lens filling an outline on a face; UV -1..1 across it. bezel = material of a frame round it."""
    m = b.m
    x0, y0, x1, y1 = poly.bounds
    p = panel(poly, face, 0.10 if m.level == 2 else 0.6, off, tol=0.002 if m.level == 2 else 0.01)
    if p is None:
        return
    U = (p[2] - [(x0 + x1) / 2, (y0 + y1) / 2]) / [(x1 - x0) / 2, (y1 - y0) / 2]
    P = p[0]
    if bulge:
        P = P + p[3] * (bulge * np.clip(1 - (U ** 2).sum(1) * 0.6, 0, 1))[:, None]
    asp = (x1 - x0) / max(y1 - y0, 0.01)
    m.add((P, p[1], U, p[3]), mat, group, lod, uv2=((b.m.piece * 0.618) % 1.0, asp), both=both, small=False)
    if bezel and m.level == 2:
        ring = poly.buffer(bw, join_style=1, quad_segs=1).difference(poly.buffer(0.001))
        m.add(panel(ring, face, 0.3, bout, bout - off + 0.012), bezel, group, both=both, rust=0.3, cast=False)


def round_lamp(b, face, cx, cy, r, mat="lamp", bezel="chrome", both=True, out=0.012, group="body", hood=0.0, bw=0.018):
    """Sealed beam in its ring: standing upright whatever the body does behind it."""
    m = b.m
    P = face.at([(cx, cy)])[0]
    f = np.sign(face.out[2])
    zs = [face.at([(cx + dx, cy + dy)])[0][2] * f for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r))]
    z = max(zs) + out
    back = min(zs) - 0.02
    c = V(cx, cy, 0)
    ax = V(0, 0, f)
    n = 20
    ring = [(back, r + bw), (z - 0.006, r + bw), (z, r + bw * 0.6), (z - 0.004, r), (z - 0.014, r - 0.003)]
    if m.level == 2:
        m.add(K.lathe([(back, r + bw * 0.4)] + ring[0:] + [(back, r - 0.003), (back, r + bw * 0.4)], c, ax, n), bezel, group, both=both, angle=50, rust=0.3)
    prof = [(z - 0.014, r * 1.0), (z - 0.004, r * 0.72), (z + 0.002, r * 0.38), (z + 0.004, 0)] if m.level == 2 else [(z, r), (z, 0)]
    q = K.lathe(prof, c, ax, n)
    U = (q[0][:, :2] - [cx, cy]) / r
    m.add((q[0], q[1], U, None), mat, group, uv2=((m.piece * 0.618) % 1.0, 1.0), both=both, small=False)


def grille(b, face, poly, kind="bars", n=8, mat="chrome", depth=0.05, group="body", t=0.008, both=False, frame=None, vn=14):
    """Opening with a dark back wall and real bars in it."""
    m = b.m
    x0, y0, x1, y1 = poly.bounds
    if m.level < 2:
        m.add(panel(poly, face, 0.6, -0.01, tol=0.01), "grille", group, both=both, uv2=(1.0 if kind == "bars" else 0.0, 0), small=False)
        return
    m.add(panel(poly, face, 0.4, -depth), "grille", group, both=both, uv2=(0.0, 0))
    wall = panel(Polygon(np.asarray(poly.buffer(0.05).exterior.coords), [np.asarray(poly.exterior.coords)]), face, 0.15, 0.0, depth, flange_only=True)
    if wall:
        P, F, T, N = wall
        ok = shapely.distance(poly.exterior, shapely.points(P[:, :2])) < 0.02
        m.add((P, F[ok[F].all(1)], T, None), "rubber", group, both=both)

    def bar(p0, p1, th, dep):
        k = max(2, int(np.hypot(*(np.array(p1) - p0)) / 0.12) + 1)
        q = np.linspace(p0, p1, k)
        o = np.array([1, 0]) if abs(p1[1] - p0[1]) > abs(p1[0] - p0[0]) else np.array([0, 1])
        r = []
        for sg, dd in ((-1, -dep), (-1, -0.004), (1, -0.004), (1, -dep)):
            r.append(face.at(q + o * th / 2 * sg, dd + (0.004 if dd > -0.005 else 0)))
        m.add(strip(r, out=face.out), mat, group, both=both, angle=30, rust=0.25)

    if kind in ("bars", "egg"):
        for y in np.linspace(y0, y1, n + 2)[1:-1]:
            g = LineString([(x0 - 1, y), (x1 + 1, y)]).intersection(poly)
            for l in getattr(g, "geoms", [g]):
                if l.geom_type == "LineString" and l.length > 0.03:
                    c = np.asarray(l.coords)
                    bar(c[0], c[-1], t, 0.03)
    if kind in ("vert", "egg"):
        for x in np.linspace(x0, x1, vn + 2)[1:-1]:
            g = LineString([(x, y0 - 1), (x, y1 + 1)]).intersection(poly)
            for l in getattr(g, "geoms", [g]):
                if l.geom_type == "LineString" and l.length > 0.03:
                    c = np.asarray(l.coords)
                    bar(c[0], c[-1], t * 0.7, 0.025)
    if frame:
        m.add(panel(poly.buffer(0.016, quad_segs=3).difference(poly), face, 0.15, 0.012, 0.03), frame, group, both=both, rust=0.3)


# ---- small things ------------------------------------------------------------------------------------------------------------------------------------------
def handle(b, name, s, y, kind="pull", mat="chrome"):
    """Door handle on the outside: 'pull' (a bow with a button), 'flap' (a flat pocket), 'grab' (modern)."""
    h, m = b.h, b.m
    if m.level < 2:
        return
    g = "door_" + name + "l"
    P = h.side.at([(s, y)])[0]
    n = h.side.normal([(s, y)])[0]
    if kind == "flap":
        r = rect(s - 0.085, s + 0.085, y - 0.03, y + 0.03, 0.012)
        m.add(panel(r, h.side, 0.2, 0.004, 0.006), mat, g, both=True, cast=False)
        m.add(panel(r.buffer(-0.012), h.side, 0.2, 0.0055), "rubber", g, both=True, cast=False)
        m.add(panel(rect(s - 0.075, s + 0.075, y + 0.002, y + 0.024, 0.006), h.side, 0.2, 0.014, 0.01), mat, g, both=True, cast=False)
    else:
        z = h.L / 2 - s
        a = P + n * 0.004
        w = 0.085
        pts = np.array([a + V(0, 0, w), a + n * 0.030 + V(0, 0, w * 0.75), a + n * 0.034, a + n * 0.030 - V(0, 0, w * 0.75), a - V(0, 0, w)])
        o = K.outline([(-0.006, -0.013), (0.006, -0.013), (0.006, 0.013), (-0.006, 0.013)], 0.005, 2)
        m.add(sweep(K.curve(pts, 9), o), mat if kind == "pull" else "trim", g, both=True, angle=50, cast=False)
        if kind == "pull":
            m.add(K.cyl(a - V(0, 0, w * 1.1), a - V(0, 0, w * 1.1) + n * 0.014, 0.011, 8), mat, g, both=True, cast=False)
        m.add(K.cyl(a - V(0, 0.03, w * 0.9), a - V(0, 0.03, w * 0.9) + n * 0.003, 0.009, 8), "steel", g, both=True, cast=False)


def mirror_door(b, door, s, y, size=(0.17, 0.11), kind="modern", mat="paint", only_left=False, arm=0.05, zone=0):
    h, m = b.h, b.m
    if m.level < 1:
        return
    g = ("door_" + door + "l") if door in b.doors else "body"
    if m.level < 2 and ("door_" + door + "l") not in m.pose and ("door_" + door + "r") not in m.pose:
        g = "body"
    P = h.side.at([(s, y)])[0]
    w, hh = size
    c = P + V(arm + w / 2, 0.03, 0.01)
    if m.level < 2:
        m.add(K.box(c, (w + arm, hh, 0.05), 0.0), mat if kind == "modern" else "chrome", g, both=not only_left, uv2=(0, zone))
        return
    if kind == "modern":
        st = [[-0.045, 0, w * 0.50, hh * 0.52, hh * 0.48, 3.5, 3.5], [0.0, 0, w * 0.50, hh * 0.5, hh * 0.48, 3.2, 3.2], [0.05, 0, w * 0.42, hh * 0.40, hh * 0.40, 2.6, 2.6], [0.085, 0, w * 0.22, hh * 0.2, hh * 0.22, 2.2, 2.2]]
        q = K.loft(st, 6, 14, (0, 0.01))
        m.add(K.move(q, c), mat, g, both=not only_left, uv2=(0, zone), rust=0.05)
        m.add(K.tube(np.array([P - V(0.02, 0, 0), P + V(arm * 0.6, 0.0, 0.01), c - V(w * 0.35, hh * 0.25, -0.02)]), 0.017, 6, squash=0.7), "trim", g, both=not only_left)
    elif kind == "chrome":
        m.add(K.lathe([(-0.02, 0), (-0.02, hh * 0.52), (0.0, hh * 0.56), (0.02, hh * 0.45), (0.04, 0)], c, V(0, 0, 1), 16), "chrome", g, both=not only_left, angle=50)
        m.add(K.tube(np.array([P, P + V(arm * 0.7, 0.01, 0), c - V(0, hh * 0.4, 0)]), 0.008, 6), "chrome", g, both=not only_left)
        w = hh
    else:  # tall truck mirror on arms
        m.add(K.box(c, (w, hh, 0.03), 0.012), "chrome" if kind == "west" else "trim", g, both=not only_left)
        for dy in (-0.42, 0.42):
            m.add(K.tube(np.array([P + V(0, dy * hh * 0.6, 0.05), c + V(0, dy * hh, 0)]), 0.008, 6), "steel", g, both=not only_left)
    if m.level == 2:
        a = np.array([[-w / 2, -hh / 2], [w / 2, -hh / 2], [w / 2, hh / 2], [-w / 2, hh / 2]]) * 0.86
        z = {"modern": -0.047, "chrome": -0.022}.get(kind, -0.017)
        P4 = np.column_stack([a[:, 0], a[:, 1], np.full(4, z)]) + c
        if kind == "chrome":
            t = np.linspace(0, 2 * np.pi, 12, endpoint=False)
            P4 = np.column_stack([np.cos(t) * hh * 0.45, np.sin(t) * hh * 0.45, np.full(12, z)]) + c
        n = len(P4)
        F = np.stack([np.zeros(n - 2, int), np.arange(1, n - 1), np.arange(2, n)], 1)
        m.add((P4, orient(P4, F, np.tile([0, 0, -1.0], (n, 1))), np.zeros((n, 2)), None), "mirror", g, both=not only_left)


def wipers(b, xs=(0.12, -0.55), length=0.5, park=8.0, mat="rubber"):
    h, m = b.h, b.m
    if m.level < 2:
        return
    for x in xs:
        base = np.interp(x, h.X["wind_base"][:, 1], h.X["wind_base"][:, 2])
        a = np.radians(park)
        q = np.array([[x, base + 0.015], [x + np.cos(a) * length * 0.55, base + 0.035 + np.sin(a) * length * 0.55]])
        P = h.wind.at(q, 0.022)
        m.add(K.tube(P, 0.006, 5), mat, "body", cast=False)
        f = np.linspace(0.12, 1.0, 5)
        q2 = np.stack([x + np.cos(a) * length * f, base + 0.045 + np.sin(a) * length * f], 1)
        m.add(K.tube(h.wind.at(q2, 0.010), 0.006, 4, squash=1.6), mat, "body", cast=False)
        m.add(K.cyl(P[0] - V(0, 0.02, 0), P[0] + V(0, 0.012, 0), 0.013, 8), mat, "body", cast=False)


def flat_decal(m, c, right, up, w, h, uv, mat="decal", group="body", both=False, off=0.0, base=0.0):
    """A flat picture: uv = (u0, v0, u1, v1) in the lettering picture (v down). base = what the letters are painted on: 0 first colour, 1 second colour, 0.5 a cargo box."""
    c, r, u = np.asarray(c, float), K.unit(right), K.unit(up)
    n = np.cross(r, u)
    P = np.array([c - r * w / 2 - u * h / 2, c + r * w / 2 - u * h / 2, c + r * w / 2 + u * h / 2, c - r * w / 2 + u * h / 2]) + n * off
    T = np.array([[uv[0], uv[3]], [uv[2], uv[3]], [uv[2], uv[1]], [uv[0], uv[1]]])
    N = np.tile(n, (4, 1))
    m.add((P, orient(P, np.array([[0, 1, 2], [0, 2, 3]]), N), P[:, :2] * 0, N), mat, group, uv2=T, both=both, cull=False, cast=False, rust=base)


def side_decal(b, u0, u1, y0, y1, uv, mat="lettering", off=0.0022, face=None, both=True, group=None, on_b=False):
    """Lettering lying on the body side. Reads the right way round on both sides. on_b: it lies on the second colour."""
    h, m = b.h, b.m
    if m.level < 1:
        return
    ch = face or h.side
    n = 8 if m.level == 2 else 3
    ny = 4 if m.level == 2 else 2
    q = np.stack(np.meshgrid(np.linspace(u0, u1, n), np.linspace(y0, y1, ny)), -1)
    P = ch.at(q.reshape(-1, 2), off).reshape(ny, n, 3)
    N = ch.normal(q.reshape(-1, 2)).reshape(ny, n, 3)
    s = strip(P, N)
    fu = (s[0][:, 2] - s[0][:, 2].min()) / np.ptp(s[0][:, 2]) if ch is h.side else (s[0][:, 0] - s[0][:, 0].min()) / np.ptp(s[0][:, 0])
    fv = (s[0][:, 1] - s[0][:, 1].min()) / np.ptp(s[0][:, 1])
    v = uv[3] + (uv[1] - uv[3]) * fv
    g = group or "body"
    for side in ((1, -1) if both else (1,)):
        # standing on the left side of the car its front is on the left hand
        if ch is h.side:
            f = 1 - fu if side == 1 else fu
        else:
            f = fu if face.out[2] > 0 else 1 - fu
        mm = s if side == 1 else mirror(s)
        gg = g if side == 1 else g.replace("_fl", "_fr").replace("_rl", "_rr")
        m.add(mm, mat, gg, uv2=np.stack([uv[0] + (uv[2] - uv[0]) * f, v], 1), cull=False, cast=False, rust=1.0 if on_b else 0.0)


def plate(b, y, rear=True, x=0.0, group="body", out=0.012, holder=True, off=None):
    """Number plate; which one of the eight plates in the picture is up to the car (material lettering row = shader)."""
    if b.m.level < 2:
        return
    face = b.h.tail if rear else b.h.nose
    P = face.at([(x, y)])[0]
    f = -1 if rear else 1
    z = P[2] + f * (out if off is None else off)
    b.m.add(K.box((x, y, z - f * 0.004), (0.318, 0.165, 0.006), 0.006), "steel", group, rust=0.6)
    flat_decal(b.m, (x, y, z), (f, 0, 0), (0, 1, 0), 0.305, 0.152, (0.0, 0.0, 1.0, 1.0), "decal", group, off=0.0005)


def aerial(b, s=None, x=None, length=0.8, lean=20):
    h, m = b.h, b.m
    if m.level < 2:
        return
    s = s if s is not None else h.d["wind"][0] - 0.25
    x = x if x is not None else -(float(h.S(np.array([s]), h.belt(np.array([s])))[0]) - 0.09)
    P = h.hood.at([(s, x)])[0]
    a = np.radians(lean)
    m.add(K.tube(np.array([P, P + V(0, np.cos(a) * length, -np.sin(a) * length)]), [0.0035, 0.0015], 4), "steel", "body")
    m.add(K.cyl(P, P + V(0, 0.02, 0), 0.011, 8), "trim", "body")
