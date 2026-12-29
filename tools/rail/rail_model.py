# rail_model.py (D-227) - what railway models are made of: the materials of shaders/train.gdshader, flat panels with pressed ribs, decals, trucks, couplers, ladders.
# Frame: metres, x = right, y = up from the top of the rail, z along the track. Vertex data as for cars (tools/vehicles/cars/car_model.py): COLOR = soft shadow, worn edge,
# rust nearness, material number / 255; UV by material; UV2 = (piece number, colour zone) or the place in assets/rail/letters.png on decals (UV.x = how they vary).
# Depends on: ../vehicles/bike_kit.py, ../vehicles/cars/car_model.py (python with Blender's bpy).
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "../vehicles"), os.path.join(HERE, "../vehicles/cars")]
import bpy  # noqa: F401
import bike_kit as K
import car_model as CM

MATS = ["paint", "timber", "concrete", "rail", "rust", "under", "wheel", "plank", "galv", "decal", "graffiti", "dark_glass", "lamp", "rubber", "panel", "grain", "coal",
        "sign", "box_paint", "cloth", "grille", "seat", "dash", "alu", "soil", "white_line", "glass", "earth"]
CM.MATS[:] = MATS
CM.MAT.clear()
CM.MAT.update({n: i for i, n in enumerate(MATS)})
SPOTS = json.load(open(os.path.join(HERE, "letters.json")))["spots"] if os.path.exists(os.path.join(HERE, "letters.json")) else {}
V, X, Y, Z = K.V, K.X, K.Y, K.Z
box, cyl, lathe, tube, plate, outline, join, turn, move, mirror = K.box, K.cyl, K.lathe, K.tube, K.plate, K.outline, K.join, K.turn, K.move, K.mirror


class Model(CM.Model):
    """level 2 = near, 1 = mid, 0 = far."""

    def many(self, ms, mat, **kw):
        ms = [m for m in ms if m is not None]
        if ms:
            self.add(join([m[:3] for m in ms]), mat, **kw)

    def paint(self, m, zone=0.0, **kw):
        self.add(m, "paint", uv2=((self.piece * 0.61803) % 1.0, zone), **kw)


def quad(a, b, c, d, nu=1, nv=1, uv=None):
    """Flat piece a-b-c-d (a -> b = u, a -> d = v; seen from the side where a, b, c, d run counter-clockwise), cut into nu x nv."""
    a, b, c, d = [np.asarray(q, float) for q in (a, b, c, d)]
    u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1))
    u, v = u.ravel()[:, None], v.ravel()[:, None]
    P = a * (1 - u) * (1 - v) + b * u * (1 - v) + c * u * v + d * (1 - u) * v
    F = []
    n = nu + 1
    for j in range(nv):
        for i in range(nu):
            k = j * n + i
            F += [[k, k + 1, k + n + 1], [k, k + n + 1, k + n]]
    T = np.hstack([u * np.linalg.norm(b - a), v * np.linalg.norm(d - a)]) if uv is None else np.hstack([uv[0] + (uv[2] - uv[0]) * u, uv[1] + (uv[3] - uv[1]) * v])
    return P, np.array(F), T


def profile_sheet(pts, a, along, n=1, close=False):
    """A sheet: 2D line pts (x to the side, h out) in the plane given by a = (origin, side dir, out dir), pushed along the vector `along`."""
    o, s, h = [np.asarray(q, float) for q in a]
    pts = np.asarray(pts, float)
    L = o + pts[:, :1] * s + pts[:, 1:2] * h
    al = np.asarray(along, float)
    m = len(pts)
    run_t = np.linspace(0, 1, n + 1)
    if n > 1:  # rows close to both ends too, so that the soft shadow there stays there
        e = 0.16 / np.linalg.norm(al)
        run_t = np.unique(np.r_[run_t, e, 1 - e] if e < 0.3 / n else run_t)
        n = len(run_t) - 1
    P = np.vstack([L + al * t for t in run_t])
    run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    T = np.vstack([np.column_stack([run, np.full(m, t * np.linalg.norm(al))]) for t in run_t])
    F = []
    for j in range(n):
        for i in range(m - 1):
            k = j * m + i
            F += [[k, k + 1, k + m + 1], [k, k + m + 1, k + m]]
    F = np.array(F)
    p, q, r = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    c = np.cross(q - p, r - p).sum(0)
    if c @ h < 0:
        F = F[:, ::-1]
    return P, F, T


def ribs(width, pitch, top, foot, depth, soft=False):
    """Profile of a panel with raised ribs: every `pitch` one with a top `top` wide and a foot `foot` wide, `depth` high."""
    n = max(1, int(round(width / pitch)))
    p = width / n
    pts = [(0, 0)]
    for i in range(n):
        c = (i + 0.5) * p
        if soft and p - foot > 0.5:
            pts += [(c - foot / 2 - 0.13, 0)]
        pts += [(c - foot / 2, 0), (c - top / 2, depth), (c + top / 2, depth), (c + foot / 2, 0)]
        if soft and p - foot > 0.5:
            pts += [(c + foot / 2 + 0.13, 0)]
    pts.append((width, 0))
    return pts


def decal(m, spot, c, right, up, w=None, h=None, vary=1, off=0.004, mat="decal", side=0, lod=0, base=0):
    """A piece of the lettering picture on a flat side: c = its middle, right / up = its directions, w or h = size in metres (the other follows).
    side = a whole number 0..9 (what varies differs by it), base = what it is painted on: 0 colour A, 1 / 2 container, lower / upper, 3 punched sheet, 4 colour B."""
    x0, y0, x1, y1 = SPOTS[spot] if isinstance(spot, str) else spot
    asp = (x1 - x0) / (y1 - y0)
    if w is None:
        w = h * asp
    elif h is None:
        h = w / asp
    r, u = K.unit(right), K.unit(up)
    n = np.cross(r, u)
    c = np.asarray(c, float) + n * off
    P = np.array([c - r * w / 2 - u * h / 2, c + r * w / 2 - u * h / 2, c + r * w / 2 + u * h / 2, c - r * w / 2 + u * h / 2])
    F = np.array([[0, 1, 2], [0, 2, 3]])
    S = 2048.0
    uv2 = np.array([[x0, y1], [x1, y1], [x1, y0], [x0, y0]], float) / S
    T = np.tile([float(vary), side + 10.0 * base], (4, 1))
    m.add((P, F, T, np.tile(n, (4, 1))), mat, uv2=uv2, lod=lod, small=False, cull=False, cast=False)


def bolts(points, axis, r=0.014, h=0.012, sides=6):
    return [cyl(np.asarray(p, float), np.asarray(p, float) + K.unit(axis) * h, r, sides) for p in points]


def freight_truck(m, z0, r=0.457, base=1.78, axles=2, mat="under", load=1.0):
    """Three-piece truck round z0: wheelsets, side frames with windows, bolster, springs, brake beams."""
    L = m.level
    zs = [z0 + (i - (axles - 1) / 2) * base for i in range(axles)]
    for z in zs:
        for s in (-1, 1):
            pr = [(0.0, 0.0), (0.0, 0.10), (0.018, 0.12), (0.030, r * 0.62), (0.006, r * 0.80), (0.0, r - 0.012), (0.012, r), (0.095, r + 0.004), (0.108, r + 0.026), (0.132, r + 0.022), (0.134, r * 0.84),
                  (0.098, r * 0.64), (0.105, 0.13), (0.135, 0.11), (0.16, 0.085), (0.16, 0.0)]
            w = lathe([(-a, b) for a, b in pr] if s > 0 else [(-a, b) for a, b in pr], V(s * 0.825, r, z), V(s, 0, 0), 28 if L == 2 else (14 if L == 1 else 10))
            m.add(w, "wheel", rust=0.4, angle=30)
        m.add(cyl(V(-0.7, r, z), V(0.7, r, z), 0.082, 10), "rust", lod=1)
    for s in (-1, 1):
        x = s * 0.985
        a, b = zs[0], zs[-1]
        for k in range(axles - 1):
            p, q = zs[k], zs[k + 1]
            c = (p + q) / 2
            o = outline([(p - 0.20, 0.47, 0.03), (p - 0.20, 0.60, 0.05), (p + 0.10, 0.66, 0.08), (c - 0.42, 0.80, 0.08), (c + 0.42, 0.80, 0.08), (q - 0.10, 0.66, 0.08), (q + 0.20, 0.60, 0.05), (q + 0.20, 0.47, 0.03),
                         (q - 0.13, 0.47, 0.03), (q - 0.18, 0.40, 0.05), (c + 0.36, 0.17, 0.07), (c - 0.36, 0.17, 0.07), (p + 0.18, 0.40, 0.05), (p + 0.13, 0.47, 0.03)], 0, 3)
            holes = [outline([(c - 0.27, 0.30, 0.03), (c + 0.27, 0.30, 0.03), (c + 0.27, 0.66, 0.05), (c - 0.27, 0.66, 0.05)], 0, 3)]
            for g in (-1, 1):
                holes.append(outline([(c + g * 0.36, 0.36, 0.02), (c + g * 0.36, 0.64, 0.02), (c + g * 0.60, 0.54, 0.02), (c + g * 0.60, 0.46, 0.02)][::-1 if g < 0 else 1], 0, 2))
            m.add(side_frame(o, holes if L > 0 else [], x, 0.15, 0.014 if L == 2 else 0.0), mat, rust=0.35, small=False)
            if L > 0:  # springs in the window and the bolster's end
                for i in range(3 if L == 2 else 2):
                    zz = c + (i - (1 if L == 2 else 0.5)) * 0.17
                    if L == 2:
                        t = np.linspace(0, 1, 44)
                        m.add(tube(np.column_stack([x + 0.062 * np.cos(t * 5 * 2 * np.pi), 0.31 + t * 0.215, zz + 0.062 * np.sin(t * 5 * 2 * np.pi)]), 0.0125, 5), "rust", rust=0.5, angle=60, cull=False)
                    else:
                        m.add(cyl(V(x, 0.31, zz), V(x, 0.52, zz), 0.07, 7), "rust", rust=0.5)
                m.add(box(V(x, 0.59, c), (0.24, 0.13, 0.46), 0.02), mat, rust=0.3)
        for z in zs:  # bearing, adapter, end cap with its three bolts
            m.add(cyl(V(x - s * 0.09, r, z), V(x + s * 0.13, r, z), 0.105, 14, bevel=0.012), mat, lod=1, rust=0.3)
            if L == 2:
                m.add(cyl(V(x + s * 0.13, r, z), V(x + s * 0.155, r, z), 0.075, 12, bevel=0.006), "rust")
                m.many(bolts([V(x + s * 0.155, r + 0.045 * math.cos(q), z + 0.045 * math.sin(q)) for q in (0.3, 2.4, 4.5)], V(s, 0, 0), 0.013, 0.016), "rust")
                m.add(box(V(x, r + 0.085, z), (0.17, 0.075, 0.24), 0.015), mat)
    c = (zs[0] + zs[-1]) / 2
    m.add(box(V(0, 0.62, c), (1.9, 0.24, 0.36), 0.03), mat, small=False)
    m.add(cyl(V(0, 0.70, c), V(0, 0.84, c), 0.19, 14), mat, lod=1)
    if L == 2:
        for g in (-1, 1):
            zb = c + g * (base / 2 - r - 0.10)
            m.add(box(V(0, 0.36, zb), (1.62, 0.07, 0.09), 0.01), mat)
            for s in (-1, 1):
                a = np.radians(np.linspace(-32, 32, 6))
                sh = np.array([V(s * 0.765, r + (r + 0.018) * math.sin(q) - 0.03, zs[0 if g < 0 else -1] - g * (r + 0.022) * math.cos(q)) for q in a])
                m.add(tube(sh, 0.026, 4), "rust")


def side_frame(o, holes, x, w, bevel):
    """Outline (z, y) as a plate w thick with its middle at x."""
    P, F, T = plate(np.column_stack([o[:, 0], o[:, 1]]), w, V(0, 0, 0), Z, Y, bevel, holes, True)
    Q = np.column_stack([P[:, 2] - w / 2 + x, P[:, 1], P[:, 0]])
    return K.fix((Q, F, T)) if not holes else (Q, F[:, ::-1], T)


def coupler(m, z, d, y=0.84, mat="under"):
    """Knuckle coupler, its hose, cut lever; z = end of the car's sill, d = +1 / -1 outwards."""
    L = m.level
    m.add(box(V(0, y, z + d * 0.16), (0.17, 0.17, 0.42), 0.02), mat, small=False)
    if L == 0:
        m.add(box(V(0, y, z + d * 0.46), (0.30, 0.26, 0.24), 0.02), "rust", small=False)
        return
    o = outline([(-0.05, 0.0, 0.02), (0.15, 0.02, 0.04), (0.19, 0.12, 0.03), (0.20, 0.30, 0.03), (0.10, 0.33, 0.03), (0.10, 0.18, 0.04), (0.00, 0.17, 0.03), (-0.08, 0.31, 0.04), (-0.17, 0.27, 0.05), (-0.17, 0.05, 0.05)], 0, 3)
    P, F, T = plate(o, 0.27, V(0, y - 0.135, z + d * 0.33), Y, V(0, 0, d), 0.012 if L == 2 else 0.0)
    m.add((P, F, T), "rust", rust=0.5, small=False)
    if L == 2:
        m.add(cyl(V(-0.13 * d, y - 0.16, z + d * 0.55), V(-0.13 * d, y + 0.16, z + d * 0.55), 0.022, 8), "rust")
        s = -d
        h = K.curve([V(0.27 * s, y - 0.02, z - d * 0.05), V(0.28 * s, y - 0.10, z + d * 0.14), V(0.26 * s, y - 0.34, z + d * 0.20), V(0.20 * s, y - 0.50, z + d * 0.27)], 14)
        m.add(tube(h, 0.024, 8), "rubber")
        m.add(cyl(h[-1], h[-1] + V(-0.03 * s, -0.05, 0.05 * d), 0.036, 8), "rust")
        cut = K.bent([V(1.42 * s, y - 0.34, z + d * 0.06), V(1.42 * s, y - 0.06, z + d * 0.06), V(0.3 * s, y - 0.02, z + d * 0.10), V(0.05 * s, y + 0.20, z + d * 0.40)], 0.06, 4)
        m.add(tube(cut, 0.012, 6), "rust")


def ladder(m, c, out, y0, y1, w=0.46, pitch=0.42, mat="paint", zone=0.0, stand=0.075, stiles=True):
    """Rungs and stiles on a wall: c = foot of its middle line on the wall (y ignored), out = away from the wall."""
    if m.level < 1:
        return
    out = K.unit(out)
    side = np.cross(Y, out)
    c = np.asarray(c, float) * [1, 0, 1]
    ms = []
    n = int((y1 - y0) / pitch)
    for i in range(n + 1):
        y = y0 + i * pitch
        a, b = c + side * -w / 2 + Y * y, c + side * w / 2 + Y * y
        ms.append(tube(K.bent([a, a + out * stand, b + out * stand, b], 0.02, 2), 0.0105, 6) if m.level == 2 and not stiles else cyl(a + out * stand, b + out * stand, 0.0115, 6))
    if stiles:
        for s in (-1, 1):
            ms.append(box(c + side * s * w / 2 + out * (stand - 0.005) + Y * (y0 + y1) / 2, (0.05 if abs(side[0]) > 0.5 else 0.012, y1 - y0 + 0.16, 0.012 if abs(side[0]) > 0.5 else 0.05)))
            for y in (y0, (y0 + y1) / 2, y1):
                q = c + side * s * w / 2 + Y * y
                ms.append(cyl(q, q + out * stand, 0.012, 5))
    P = join(ms)
    m.add(P, mat, uv2=(0.37, zone), lod=1, small=False)


def grab(m, a, b, out, mat="paint", zone=0.0):
    out = K.unit(out) * 0.07
    a, b = np.asarray(a, float), np.asarray(b, float)
    m.add(tube(K.bent([a, a + out, b + out, b], 0.025, 3), 0.0105, 6), mat, uv2=(0.2, zone))


def brake_wheel(m, c, d, mat="rust"):
    if m.level == 0:
        return
    c = np.asarray(c, float)
    a = np.linspace(0, 2 * np.pi, 21)[:-1]
    ring = np.column_stack([c[0] + 0.27 * np.cos(a), c[1] + 0.27 * np.sin(a), np.full(20, c[2] + d * 0.16)])
    m.add(tube(ring, 0.014, 6, closed=True), mat)
    for q in a[::4]:
        m.add(cyl(c + V(0, 0, d * 0.12), c + V(0.27 * math.cos(q), 0.27 * math.sin(q), d * 0.16), 0.010, 5), mat)
    m.add(box(c + V(0, -0.02, d * 0.05), (0.20, 0.28, 0.12), 0.02), mat, small=False)


def underframe(m, half, y, ends=True):
    """Centre sill, cross bearers, side sill lips, brake gear below a floor at height y, from -half to half."""
    m.add(box(V(0, y - 0.24, 0), (0.34, 0.40, 2 * half), 0.0), "under", small=False, rust=0.3)
    L = m.level
    n = 6 if L == 2 else 3
    for i in range(n):
        z = (i / (n - 1) - 0.5) * 2 * (half - 1.6)
        for s in (-1, 1):
            o = [(0.17, -0.02), (1.42, -0.02), (1.42, -0.12), (0.17, -0.36)]
            P, F, T = plate(outline(o), 0.10, V(0, y, z - 0.05), Z, Y)
            m.add((P * [s, 1, 1], F if s > 0 else F[:, ::-1], T), "under", rust=0.3)
    if L < 1:
        return
    m.add(cyl(V(0.75, y - 0.42, -1.0), V(0.75, y - 0.42, 0.1), 0.19, 14, bevel=0.03), "under", rust=0.3)   # reservoir
    m.add(cyl(V(0.62, y - 0.40, 1.0), V(0.62, y - 0.40, 1.55), 0.15, 12, bevel=0.02), "under", rust=0.3)   # brake cylinder
    if L == 2:
        m.add(cyl(V(0.62, y - 0.40, 1.55), V(0.62, y - 0.40, 2.1), 0.03, 8), "rust")
        m.add(box(V(0.62, y - 0.40, 2.12), (0.70, 0.03, 0.07)), "rust")
        m.add(cyl(V(0.32, y - 0.40, 2.12), V(0.30, y - 0.38, half - 2.5), 0.016, 6), "rust")
        m.add(cyl(V(0.92, y - 0.40, 2.12), V(0.35, y - 0.38, -half + 2.5), 0.016, 6), "rust")
        m.add(tube(K.curve([V(-0.45, y - 0.30, -half + 0.3), V(-0.45, y - 0.42, -2.0), V(-0.42, y - 0.36, 1.0), V(-0.45, y - 0.30, half - 0.3)], 20), 0.022, 7), "rust")
        m.add(box(V(1.05, y - 0.35, -1.9), (0.34, 0.30, 0.42), 0.03), "under")


def end_sill(m, half, y, zone=0.0):
    for d in (-1, 1):
        m.paint(box(V(0, y - 0.14, d * (half - 0.06)), (2.94, 0.28, 0.12), 0.0), zone, small=False)
        for s in (-1, 1):  # sill steps at the corners
            z = d * (half - 0.32)
            x = s * 1.44
            if m.level == 2:
                m.paint(tube(K.bent([V(x, y - 0.1, z - 0.19), V(x, y - 0.62, z - 0.19), V(x, y - 0.62, z + 0.19), V(x, y - 0.1, z + 0.19)], 0.04, 3), 0.014, 6), zone)
                m.paint(tube([V(x, y - 0.34, z - 0.19), V(x, y - 0.34, z + 0.19)], 0.012, 6), zone)


def finish(name, build, out, info, fast=False):
    """build(level) -> Model. Writes <out>/<name>.bin / .json."""
    lv = [build(k).finish() for k in (2, 1, 0)]
    P = np.vstack([s[1] for s in lv[0]])
    info = dict(info, min=P.min(0).round(3).tolist(), max=P.max(0).round(3).tolist(), length=float(np.ptp(P[:, 2])))
    r = write(os.path.join(out, name), lv[0], lv[1], lv[2], info, 12 if fast else 26)
    print("%-18s near %6d mid %5d far %5d" % (name, r["near"], r["mid"], r["far"]), flush=True)


def write(path, near, mid, far, info, rays):
    blobs, parts, at = [], {}, 0
    for name, its, reach, n in (("near", near, 0.75, rays), ("mid", mid, 0.6, 16), ("far", far, 0.6, 14)):
        A, I, keep = CM.soup(its)
        t = CM.bvh(its)
        A, I = CM.visible(A, I, t, keep, 22)
        CM.shade(A, CM.bvh([s for s in its if s[10]]), n, reach)
        A[:, 8] = {"near": lambda a: 1 - (1 - a) * 0.85, "mid": lambda a: 1 - (1 - a) * 0.6, "far": lambda a: 1 - (1 - a) * 0.45}[name](A[:, 8])  # few points far away: a dark corner would shade a whole wall
        if name != "near":
            A[:, 9] *= 0.3
        at = CM.pack(blobs, parts, name, A, I, at)
    open(path + ".bin", "wb").write(b"".join(blobs))
    json.dump({"parts": parts, "info": info}, open(path + ".json", "w"))
    return {k: v["tris"] for k, v in parts.items()}
