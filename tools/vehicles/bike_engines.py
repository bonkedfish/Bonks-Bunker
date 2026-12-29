# bike_engines.py (D-223) - the motorcycles' engines: single (air- or water-cooled), parallel twin, inline four, V-twin, flat twin. All fictional, built of cases,
# finned barrels, covers, bolts, carburettors and plugs. c = middle of the crankshaft. Outlines are (forward, up). Each returns the exhaust and intake ports.
# Depends on: bike_kit.py, bike_parts.py.
from bike_parts import *


def blob(m, *boxes):
    """The engine of the far mesh: plain blocks (middle, size)."""
    if m.level == 0:
        for c, size, mat in boxes:
            m.add(box(c, size), mat, 0)


def side_plate(m, o, r, x, h, c, mat, bevel=0.004, lod=1, n=5, screws=0, screw_in=0.010, **k):
    """A cover lying on the engine's side: outline (forward, up) with corners r, from x outward by h (h < 0 = to the left)."""
    q = outline(o, r, n)
    if h < 0:
        q = (q * [-1, 1])[::-1]
    a = X if h > 0 else -X
    m.add(plate(q, abs(h), c + X * x, a, Y, bevel), mat, lod, **k)
    if screws and m.level == 2:
        i = inset(q, screw_in)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.vstack([i, i[:1]]), axis=0), axis=1))]
        for s in np.arange(screws) / screws * L[-1]:
            j = min(np.searchsorted(L, s, side="right") - 1, len(i) - 1)
            f = (s - L[j]) / max(L[j + 1] - L[j], 1e-9)
            p = i[j] + (i[(j + 1) % len(i)] - i[j]) * f
            u = np.cross(Y, a)
            bolt(m, c + X * (x + h) + u * p[0] + Y * p[1], a, 0.0055, 0.004)


def dome(m, c, axis, r, h, mat, lod=0, step=0.25, segs=32, ring=None):
    """Round cover with a domed face."""
    m.add(lathe([(0, 0), (0, r), (h * 0.45, r), (h * 0.6, r * 0.96), (h * 0.72, r * 0.80), (h * 0.80, r * 0.76), (h * 0.96, r * 0.55), (h, r * step), (h, 0)], c, axis, segs), mat, lod)
    if ring:
        for i in range(ring):
            a = 2 * np.pi * i / ring + 0.3
            u, v, w = frame_of(axis)
            bolt(m, np.asarray(c) + w * h * 0.6 + (u * math.cos(a) + v * math.sin(a)) * r * 0.88, axis, 0.005, 0.005)


def barrel(m, base, ax, right, wx, wz, L, fins, fin_mat, core=0.80, thick=0.0032, r=0.03, taper=0.0, lod=0):
    """Finned cylinder from base along ax. right = direction of the width wx."""
    a, u = unit(ax), unit(right)
    v = np.cross(a, u)
    base = np.asarray(base, float)
    n = fins if m.level == 2 else (max(3, fins // 2) if m.level == 1 else 0)
    o = outline([(-wx / 2, -wz / 2), (wx / 2, -wz / 2), (wx / 2, wz / 2), (-wx / 2, wz / 2)], r, 4)
    m.add(plate(o * (core if n else 1.0), L, base, a, v), fin_mat, lod)
    for i in range(n):
        s = L * (i + 0.5) / n
        t = thick if m.level == 2 else L / n * 0.4
        m.add(plate(o * (1.0 + taper * (i / n - 0.5)), t, base + a * (s - t / 2), a, v, 0.0008 if m.level == 2 else 0), fin_mat, 1)
    return base + a * L


def plug(m, at, axis, to):
    a = unit(axis)
    m.add(cyl(at, at + a * 0.03, 0.007, 8), "chrome", 2)
    m.add(tube([at + a * 0.018, at + a * 0.055], [0.010, 0.009], 10), "plastic", 2)
    hose(m, [at + a * 0.05, at + a * 0.085, (at + a * 0.08 + np.asarray(to)) / 2 + Y * 0.02, to], 0.0038)


def carb(m, at, axis, size=1.0, mat="alu", filter_mat=None):
    """Carburettor with its throat along axis (toward the engine), float bowl below."""
    a = unit(axis)
    at = np.asarray(at, float)
    m.add(tube([at - a * 0.045 * size, at + a * 0.045 * size], [0.027 * size, 0.022 * size], 14), mat, 1)
    m.add(cyl(at - Y * 0.062 * size, at - Y * 0.012 * size, 0.022 * size, 12, None, 0.004), mat, 2)
    m.add(cyl(at + Y * 0.012 * size, at + Y * 0.062 * size, 0.018 * size, 12, None, 0.003), "case", 2)
    m.add(tube([at + a * 0.043 * size, at + a * 0.075 * size], 0.025 * size, 12), "plastic", 1)
    if filter_mat:
        f = at - a * 0.05 * size
        m.add(tube([f, f - a * 0.012, f - a * 0.07 * size, f - a * 0.075 * size], [0.026 * size, 0.040 * size, 0.034 * size, 0.026 * size], 18), filter_mat, 0)
        m.add(cyl(f - a * 0.073 * size, f - a * 0.08 * size, 0.034 * size, 16, None, 0.002), "chrome", 2)


def single(m, c, tilt=8.0, fins=8, water=False, mat="alu", cover="case", scale=1.0):
    c, s = np.asarray(c, float), scale
    fw = -Z
    blob(m, (c, (0.24, 0.23, 0.34), mat), (c + V(0, 0.22, -0.05), (0.15, 0.24, 0.16), "case"))
    case = [(-0.185, -0.055, 0.03), (-0.13, -0.120, 0.04), (0.07, -0.125, 0.05), (0.155, -0.060, 0.05), (0.150, 0.055, 0.04), (0.075, 0.105, 0.02), (-0.045, 0.105, 0.02), (-0.105, 0.075, 0.03), (-0.19, 0.055, 0.03)]
    side_plate(m, [(p[0] * s, p[1] * s, p[2]) for p in case], 0, -0.085, 0.17, c, mat, 0.006, 0)
    # right: clutch cover with a round lid, oil filter, kick / water pump; left: flywheel cover, sprocket cover
    side_plate(m, [(-0.135, -0.085, 0.04), (0.05, -0.105, 0.05), (0.125, -0.04, 0.05), (0.105, 0.055, 0.04), (-0.03, 0.080, 0.05), (-0.135, 0.045, 0.05)], 0, 0.085, 0.030, c, mat, 0.006, 0, screws=9)
    dome(m, c + V(0.112, 0.0, 0.055), X, 0.066, 0.022, cover, 1, ring=6)
    dome(m, c + V(0.112, -0.045, -0.075), X, 0.034, 0.024, mat, 2, ring=3)
    side_plate(m, [(-0.03, -0.095, 0.05), (0.09, -0.095, 0.05), (0.135, 0.0, 0.05), (0.085, 0.085, 0.05), (-0.03, 0.085, 0.05), (-0.075, 0.0, 0.05)], 0, -0.085, -0.032, c, mat, 0.006, 0, screws=7)
    dome(m, c + V(-0.115, 0.0, -0.030), -X, 0.062, 0.020, cover, 1, ring=5)
    side_plate(m, [(-0.175, -0.045), (-0.085, -0.055), (-0.080, 0.050), (-0.165, 0.050)], 0.02, -0.105, -0.018, c, "plastic", 0.004, 1, screws=3)
    if water:
        m.add(cyl(c + V(0.115, 0.055, -0.105), c + V(0.150, 0.055, -0.105), 0.026, 14, 0.022, 0.004), mat, 2)
    ax = rot(X, -tilt) @ Y
    b0 = c + Y * 0.10 * s + fw * 0.030
    n = 0 if water else fins
    top = barrel(m, b0, ax, X, 0.150 if not water else 0.128, 0.165 if not water else 0.140, 0.115 * s, n, "case" if not water else mat)
    top = barrel(m, top, ax, X, 0.158 if not water else 0.132, 0.180 if not water else 0.150, 0.070 * s, 0 if water else 4, mat, 0.86)
    v = np.cross(ax, X)
    lid = outline([(-0.055, -0.070), (0.055, -0.070), (0.060, 0.070), (-0.060, 0.070)], 0.025, 5)
    m.add(plate(lid, 0.045 * s, top, ax, v, 0.010), cover if water else mat, 0)
    for x in (-0.045, 0.045):
        for z in (-0.055, 0.055):
            bolt(m, top + X * x + v * z + ax * 0.037 * s, ax, 0.006, 0.010)
    side_plate(m, [(-0.035, -0.030), (0.035, -0.030), (0.030, 0.030), (-0.030, 0.030)], 0.015, 0.078, 0.012, top - ax * 0.035, mat, 0.003, 2)
    exh = top - ax * 0.035 + fw * 0.085
    inl = top - ax * 0.030 - fw * 0.085
    return {"exhaust": exh, "intake": inl, "top": top + ax * 0.045 * s, "axis": ax, "plug": top - ax * 0.03 + X * -0.080}


def twin(m, c, mat="alu", cover="alu"):
    """Upright parallel twin, dry sump look: round timing side, long primary cover."""
    c = np.asarray(c, float)
    blob(m, (c, (0.28, 0.19, 0.36), mat), (c + V(0, 0.18, -0.05), (0.22, 0.22, 0.15), "case"))
    side_plate(m, [(-0.215, -0.045, 0.04), (-0.12, -0.115, 0.05), (0.09, -0.115, 0.06), (0.155, -0.03, 0.06), (0.125, 0.080, 0.03), (-0.045, 0.080, 0.02), (-0.09, 0.060, 0.03), (-0.215, 0.060, 0.04)], 0, -0.105, 0.21, c, "alu", 0.006, 0)
    side_plate(m, [(-0.215, -0.050, 0.06), (-0.10, -0.080, 0.07), (0.06, -0.085, 0.08), (0.140, -0.005, 0.07), (0.065, 0.075, 0.08), (-0.10, 0.055, 0.06), (-0.215, 0.050, 0.06)], 0, -0.105, -0.042, c, cover, 0.012, 0, n=8, screws=10)
    side_plate(m, [(-0.05, -0.080, 0.06), (0.09, -0.075, 0.07), (0.115, 0.03, 0.05), (0.03, 0.080, 0.05), (-0.055, 0.050, 0.05)], 0, 0.105, 0.036, c, cover, 0.012, 0, n=8, screws=6)
    side_plate(m, [(-0.215, -0.045, 0.05), (-0.065, -0.050, 0.03), (-0.070, 0.055, 0.03), (-0.215, 0.050, 0.05)], 0, 0.105, 0.028, c, cover, 0.010, 0, n=6, screws=5)
    dome(m, c + V(0.140, 0.015, -0.050), X, 0.030, 0.012, "chrome", 2, ring=3)
    ax = rot(X, -4.0) @ Y
    b0 = c + Y * 0.078 - Z * 0.040
    top = barrel(m, b0, ax, X, 0.235, 0.155, 0.125, 8, "case", 0.86, 0.0034, 0.05)
    top = barrel(m, top, ax, X, 0.240, 0.175, 0.055, 4, "alu", 0.88, 0.0034, 0.05)
    v = np.cross(ax, X)
    for z in (-0.050, 0.050):
        rows = outline([(-0.105, -0.026), (0.105, -0.026), (0.105, 0.026), (-0.105, 0.026)], 0.020, 4)
        m.add(plate(rows, 0.034, top + v * z, ax, v, 0.010), cover, 0)
        for x in (-0.078, -0.026, 0.026, 0.078):
            m.add(cyl(top + v * z + X * x + ax * 0.034, top + v * z + X * x + ax * 0.044, 0.010, 6, None, 0.002), "chrome", 2)
    for s in (-1, 1):
        m.add(cyl(c + V(0.112 * s, 0.07, -0.135) * V(1, 1, 1), top + V(0.112 * s, -0.01, -0.062), 0.008, 10), "chrome", 2)  # push rod tubes
    return {"exhaust": [top + V(s * 0.070, -0.028, -0.085) for s in (-1, 1)], "intake": [top + V(s * 0.060, -0.022, 0.085) for s in (-1, 1)], "top": top + ax * 0.04, "axis": ax}


def inline4(m, c, mat="case", air=False, width=0.40, lean=28.0, cover="case"):
    c = np.asarray(c, float)
    w = width
    blob(m, (c, (0.34, 0.24, 0.38), mat), (c + V(0, 0.18, -0.13), (0.34, 0.20, 0.16), mat))
    side_plate(m, [(-0.215, -0.030, 0.04), (-0.15, -0.100, 0.05), (0.10, -0.110, 0.06), (0.165, -0.03, 0.06), (0.135, 0.085, 0.03), (-0.02, 0.105, 0.03), (-0.105, 0.115, 0.04), (-0.215, 0.080, 0.04)], 0, -w * 0.33, w * 0.66, c, mat, 0.006, 0)
    o = outline([(-0.11, -0.10), (0.09, -0.10), (0.10, 0.10), (-0.12, 0.10)], 0.04, 4)
    m.add(plate(o, 0.095, c - Y * 0.185, Y, -Z, 0.012), mat, 1)  # sump
    for s in (1, -1):
        dome(m, c + V(s * w * 0.33, 0.005, -0.03), X * s, 0.078, 0.052, mat, 0, 0.35, 32, 7)
    dome(m, c + V(w * 0.33, 0.030, 0.105), X, 0.088, 0.036, mat, 0, 0.35, 32, 8)
    side_plate(m, [(-0.18, -0.05), (-0.06, -0.06), (-0.055, 0.075), (-0.17, 0.08)], 0.03, -w * 0.33, -0.028, c, "plastic", 0.005, 1, screws=4)
    m.add(cyl(c + V(0, -0.045, -0.155), c + V(0, -0.050, -0.225), 0.034, 18, None, 0.005), "case", 1)  # oil filter
    ax = rot(X, -lean) @ Y
    b0 = c + Y * 0.085 - Z * 0.055
    wc = w * 0.92
    top = barrel(m, b0, ax, X, wc, 0.135, 0.105, 8 if air else 0, mat, 0.9, 0.003, 0.02)
    top = barrel(m, top, ax, X, wc, 0.165, 0.060, 4 if air else 0, "alu" if air else mat, 0.92, 0.003, 0.02)
    v = np.cross(ax, X)
    lid = outline([(-wc * 0.47, -0.062), (wc * 0.47, -0.062), (wc * 0.47, 0.062), (-wc * 0.47, 0.062)], 0.022, 4)
    m.add(plate(lid, 0.050, top, ax, v, 0.012), cover, 0)
    for i in range(4):
        bolt(m, top + X * (i - 1.5) * wc * 0.23 + ax * 0.050 + v * 0.045, ax, 0.007, 0.004)
        bolt(m, top + X * (i - 1.5) * wc * 0.23 + ax * 0.050 - v * 0.045, ax, 0.007, 0.004)
    xs = [(i - 1.5) * wc * 0.235 for i in range(4)]
    return {"exhaust": [top - ax * 0.035 + X * x - v * -0.0 + unit(np.cross(X, ax) * -1) * 0.0 + _front(ax) * 0.080 for x in xs], "intake": [top - ax * 0.030 + X * x - _front(ax) * 0.080 for x in xs],
            "top": top + ax * 0.05, "axis": ax}


def _front(ax):
    v = np.cross(ax, X)
    return v if v[2] < 0 else -v


def vtwin(m, c, angle=45.0, L=0.150, mat="case", cover="chrome", barrel_mat="case", scale=1.0, lean=0.0):
    """Big V-twin: long primary on the left, round cam cover with pushrod tubes on the right, gearbox behind."""
    c = np.asarray(c, float)
    s = scale
    blob(m, (c, (0.30, 0.18, 0.24), cover), (c + V(0, 0, 0.21), (0.30, 0.16, 0.22), mat), (c + V(0, 0.19, -0.08), (0.15, 0.22, 0.14), mat), (c + V(0, 0.19, 0.08), (0.15, 0.22, 0.14), mat))
    side_plate(m, [(-0.10, -0.095, 0.05), (0.09, -0.095, 0.05), (0.128, 0.0, 0.05), (0.095, 0.085, 0.04), (-0.095, 0.085, 0.04), (-0.125, 0.0, 0.05)], 0, -0.080, 0.16, c, mat, 0.006, 0)
    side_plate(m, [(-0.335, -0.060, 0.04), (-0.12, -0.075, 0.03), (-0.115, 0.075, 0.03), (-0.150, 0.105, 0.03), (-0.320, 0.095, 0.04)], 0, -0.085, 0.17, c, mat, 0.006, 0)  # gearbox
    side_plate(m, [(-0.325, -0.055, 0.07), (-0.10, -0.082, 0.07), (0.05, -0.085, 0.09), (0.112, 0.0, 0.08), (0.05, 0.085, 0.09), (-0.10, 0.075, 0.06), (-0.325, 0.080, 0.08)], 0, -0.080, -0.075, c, cover, 0.014, 0, n=9, screws=11)
    dome(m, c + V(-0.155, 0.010, 0.225), -X, 0.070, 0.016, cover, 1, 0.3, 32, 5)
    side_plate(m, [(-0.085, -0.055, 0.05), (0.08, -0.06, 0.05), (0.105, 0.01, 0.05), (0.075, 0.075, 0.03), (-0.080, 0.075, 0.03), (-0.110, 0.01, 0.05)], 0, 0.080, 0.045, c, cover, 0.010, 0, n=7, screws=8)
    dome(m, c + V(0.125, -0.005, 0.01), X, 0.040, 0.014, cover, 1, 0.3, 28, 5)
    side_plate(m, [(-0.325, -0.045, 0.04), (-0.135, -0.055, 0.04), (-0.135, 0.080, 0.04), (-0.310, 0.080, 0.05)], 0, 0.085, 0.030, c, cover, 0.008, 1, screws=6)
    out = {"exhaust": [], "intake": [], "top": [], "axis": []}
    for i, a in enumerate((-angle / 2 + lean, angle / 2 + lean)):  # front cylinder first
        ax = rot(X, a) @ Y
        b0 = c + ax * 0.088
        top = barrel(m, b0, ax, X, 0.150 * s, 0.150 * s, L * 0.68, 9, barrel_mat, 0.82, 0.0036, 0.045)
        top = barrel(m, top, ax, X, 0.158 * s, 0.165 * s, L * 0.34, 4, barrel_mat, 0.86, 0.0040, 0.04)
        v = np.cross(ax, X)
        rk = outline([(-0.072, -0.066), (0.072, -0.066), (0.072, 0.066), (-0.072, 0.066)], 0.030, 6)
        m.add(plate(rk * 0.98 * s, 0.030, top, ax, v, 0.006), cover, 0)
        m.add(plate(rk * 0.84 * s, 0.028, top + ax * 0.030, ax, v, 0.012), cover, 0)
        for x in (-0.05, 0.05):
            for z in (-0.045, 0.045):
                bolt(m, top + X * x * s + v * z * s + ax * 0.029, ax, 0.006, 0.008, "chrome")
        fr = _front(ax)
        out["top"].append(top + ax * 0.058)
        out["axis"].append(ax)
        out["exhaust"].append(top - ax * 0.022 + (fr * 0.078 if i == 0 else -fr * 0.078) * s + X * 0.030)
        out["intake"].append(top - ax * 0.020 + (-fr * 0.070 if i == 0 else fr * 0.070) * s + X * 0.030)
        for k in (0, 1):  # push rod tubes from the cam cover to the rocker box
            p0 = c + V(0.095, 0.068, (-1 if i == 0 else 1) * (0.022 + 0.040 * k))
            p1 = top + X * 0.066 * s + (fr if i == 0 else -fr) * (-0.010 + 0.036 * k)
            m.add(tube([p0, p1], 0.0085, 10), "chrome", 1)
            m.add(tube([p0, p0 + (p1 - p0) * 0.10], 0.013, 10), "chrome", 2)
            m.add(tube([p0 + (p1 - p0) * 0.5, p0 + (p1 - p0) * 0.56], 0.0115, 10), "chrome", 2)
        plug(m, top - X * 0.074 * s - ax * 0.018, unit(-X + ax * 0.5), c + V(-0.03, 0.33, 0.02))
    return out


def flat_twin(m, c, mat="alu", cover="alu"):
    """Air-cooled boxer: barrels out to both sides, tall case with a starter cover, gearbox behind."""
    c = np.asarray(c, float)
    blob(m, (c, (0.20, 0.30, 0.33), mat), (c + V(0, 0.015, -0.07), (0.66, 0.13, 0.14), mat), (c + V(0, 0.03, 0.24), (0.16, 0.18, 0.18), mat))
    side_plate(m, [(-0.16, -0.115, 0.05), (0.13, -0.115, 0.05), (0.165, -0.05, 0.04), (0.165, 0.12, 0.05), (0.12, 0.185, 0.05), (-0.07, 0.205, 0.05), (-0.16, 0.17, 0.05)], 0, -0.100, 0.20, c, mat, 0.010, 0, n=6)
    o = outline([(-0.085, -0.10, 0.05), (0.085, -0.10, 0.05), (0.085, 0.165, 0.06), (-0.085, 0.165, 0.06)], 0, 6)
    m.add(plate(o, 0.025, c - Z * 0.160, -Z, Y, 0.010), cover, 0)
    for k in range(5):
        m.add(box(c + V(0, 0.02 + k * 0.022, -0.187), (0.10, 0.007, 0.008), 0.002), "case", 2)
    side_plate(m, [(-0.345, -0.055, 0.05), (-0.155, -0.085, 0.03), (-0.155, 0.13, 0.04), (-0.27, 0.105, 0.05), (-0.345, 0.050, 0.05)], 0, -0.080, 0.16, c, mat, 0.010, 0, n=6)
    m.add(plate(outline([(-0.10, -0.15), (0.10, -0.15), (0.10, 0.10), (-0.10, 0.10)], 0.03, 4), 0.045, c - Y * 0.155, Y, -Z, 0.010), mat, 1)  # sump
    for k in range(6):
        m.add(box(c + V(0, -0.158, -0.10 + k * 0.045), (0.20, 0.012, 0.006), 0.002), mat, 2)
    out = {"exhaust": [], "intake": [], "top": [], "axis": []}
    for s in (-1, 1):
        d = unit(V(s, 0.03, 0))
        z = -0.055 if s > 0 else -0.085
        b0 = c + V(s * 0.098, 0.015, z)
        top = barrel(m, b0, d, Z, 0.150, 0.145, 0.095, 8, mat, 0.80, 0.0034, 0.05)
        top = barrel(m, top, d, Z, 0.165, 0.160, 0.055, 4, mat, 0.84, 0.0036, 0.05)
        o = outline([(-0.074, -0.062, 0.05), (0.074, -0.062, 0.05), (0.080, 0.0, 0.03), (0.074, 0.062, 0.05), (-0.074, 0.062, 0.05), (-0.080, 0, 0.03)], 0, 6)
        m.add(plate(o, 0.022, top, d, Y, 0.005), cover, 0)
        m.add(plate(o * 0.86, 0.034, top + d * 0.022, d, Y, 0.014), cover, 0)
        for k in range(3):
            m.add(box(top + d * 0.057 + Y * (k - 1) * 0.022, (0.005, 0.006, 0.09), 0.002), cover, 2)
        bolt(m, top + d * 0.056, d, 0.011, 0.007, "chrome")
        for k in (0, 1):
            m.add(tube([c + V(s * 0.10, -0.060, z - 0.030 + 0.060 * k), top - d * 0.02 + V(0, -0.056, -0.030 + 0.060 * k)], 0.0085, 8), "chrome", 2)
        out["top"].append(top + d * 0.056)
        out["axis"].append(d)
        out["exhaust"].append(top - d * 0.028 + V(0, -0.020, -0.082))
        out["intake"].append(top - d * 0.028 + V(0, 0.030, 0.082))
        plug(m, top + V(0, 0.050, -0.062) - d * 0.01, unit(V(s * 0.4, 0.6, -0.7)), c + V(s * 0.05, 0.20, -0.02))
    return out


def radiator(m, c, w, h, d=0.03, tilt=0.0, mat="case"):
    c = np.asarray(c, float)
    R = rot(X, tilt)
    P, F, T = box((0, 0, 0), (w, h, d), 0.002, None, 0.0)
    m.add((P @ R.T + c, F, np.stack([P[:, 0], P[:, 1]], 1)), "grille", 0)
    for s in (-1, 1):
        m.add(box(c + X * s * (w / 2 + 0.012), (0.026, h * 1.04, d * 1.25), 0.008, R, 0.004), mat, 1)
    for s in (-1, 1):
        m.add(box(c + R @ V(0, s * (h / 2 + 0.004), 0), (w, 0.010, d * 1.1), 0.003, R), mat, 2)


def collar(m, at, axis, r=0.027):
    """Exhaust flange with two studs."""
    a = unit(axis)
    u, v, _ = frame_of(a)
    m.add(cyl(at - a * 0.012, at + a * 0.012, r, 16, None, 0.003), "steel", 1)
    for s in (-1, 1):
        bolt(m, np.asarray(at) + u * s * (r + 0.006) + a * 0.002, a, 0.006, 0.010)
