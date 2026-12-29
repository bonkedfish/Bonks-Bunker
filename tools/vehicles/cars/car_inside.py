# car_inside.py (D-225) - what you see through the windows, under the hood, in the trunk and below: seats, dash, wheel, floor, engine, trunk well, frame, exhaust.
# Depends on: car_kit.py; b = car_body.Body.
import numpy as np
from car_kit import *


def pad(c, size, e=4.0, n=3, rot=None, puff=1.0):
    """Upholstered block: a cube blown up to a rounded cushion. n = squares per edge."""
    n = max(1, n)
    P, F, base = [], [], 0
    t = np.tan(np.linspace(-np.pi / 4, np.pi / 4, n + 1))
    for ax in range(3):
        for sg in (-1, 1):
            u, v = np.meshgrid(t, t)
            q = np.zeros(((n + 1) ** 2, 3))
            q[:, ax] = sg
            q[:, (ax + 1) % 3] = u.ravel()
            q[:, (ax + 2) % 3] = v.ravel()
            l = (np.abs(q) ** e).sum(1) ** (1 / e)
            P.append(q / l[:, None])
            i = np.arange((n + 1) ** 2).reshape(n + 1, n + 1)
            a, b, cc, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel()
            f = np.vstack([np.stack([a, b, cc], 1), np.stack([a, cc, d], 1)])
            F.append((f if sg > 0 else f[:, ::-1]) + base)
            base += (n + 1) ** 2
    P, F = np.vstack(P), np.vstack(F)
    N = np.sign(P) * np.abs(P) ** (e - 1) / (np.asarray(size) / 2)
    N /= np.linalg.norm(N, axis=1)[:, None]
    uv = P[:, [0, 2]] * np.asarray(size)[[0, 2]] / 2 + P[:, [1, 1]] * [[0.0, 0.31]]
    P = P * np.asarray(size) / 2
    if rot is not None:
        P, N = P @ rot.T, N @ rot.T
    return P + np.asarray(c, float), F, uv, N


def seat(m, x, s_back, L, w, y, head=True, bench=False, back_h=0.56, group="body", tilt=16):
    """One seat (or bench of width w): s_back = where the cushion meets the back."""
    z = L / 2 - s_back
    n = 3
    m.add(pad((x, y + 0.02, z + 0.23), (w, 0.15, 0.50), 5, n, K.rot(V(1, 0, 0), -7)), "seat", group)
    R = K.rot(V(1, 0, 0), -tilt)
    c = V(x, y + 0.08, z) + R @ V(0, back_h / 2, 0)
    m.add(pad(c, (w * 0.97, back_h, 0.13), 5, n, R), "seat", group)
    if head and not bench:
        c = V(x, y + 0.08, z) + R @ V(0, back_h + 0.10, 0.0)
        m.add(pad(c, (0.25, 0.17, 0.09), 4, 2, R), "seat", group)
        for sx in (-0.05, 0.05):
            q = V(x + sx, y + 0.08, z) + R @ V(0, back_h - 0.02, 0)
            m.add(K.tube(np.array([q, q + R @ V(0, 0.09, 0)]), 0.006, 4), "steel", group)
    if head and bench:
        for sx in (-w * 0.32, w * 0.32):
            c = V(x + sx, y + 0.08, z) + R @ V(0, back_h + 0.05, 0.0)
            m.add(pad(c, (0.24, 0.12, 0.08), 4, 2, R), "seat", group)


def bare_seat(m, x, s_back, L, w, y, back_h=0.55, tilt=16):
    """Burned out: frame and springs only."""
    z = L / 2 - s_back
    R = K.rot(V(1, 0, 0), -tilt)
    for (o, a, b, len_) in ((V(x, y, z), V(0, 0, 1), V(0, 1, 0), 0.5), (V(x, y + 0.04, z), R @ V(0, 1, 0), R @ V(0, 0, 1), back_h)):
        lo, hi = o - V(w / 2, 0, 0), o + V(w / 2, 0, 0)
        m.add(K.tube(np.array([lo, lo + a * len_, hi + a * len_, hi, lo]), 0.011, 5), "spring", "body", rust=1.0)
        for i in range(4):
            q = lo + (hi - lo) * (i + 0.5) / 4
            t = np.linspace(0, 1, 12)
            p = q + a * len_ * t[:, None] + b * (0.018 * np.cos(t * 37.7))[:, None]
            m.add(K.tube(p, 0.0045, 3), "spring", "body", rust=1.0)
        for i in range(3):
            q = lo + a * len_ * (i + 0.7) / 3.4
            m.add(K.tube(np.array([q, q + V(w, 0, 0)]), 0.005, 3), "spring", "body", rust=1.0)


def steering(m, x, y, s, L, r=0.19, tilt=28, spokes=3, mat="trim", big=False):
    z = L / 2 - s
    ax = K.rot(V(1, 0, 0), tilt if not big else 60) @ V(0, 0, -1)
    u, v, _ = K.frame_of(ax, V(0, 1, 0))
    c = V(x, y, z)
    t = np.linspace(0, 2 * np.pi, 15)[:-1]
    ring = c + r * (np.cos(t)[:, None] * u + np.sin(t)[:, None] * v)
    m.add(K.tube(ring, 0.014 if not big else 0.016, 6, closed=True), mat, "body")
    for i in range(spokes):
        a = np.pi / 2 + 2 * np.pi * i / spokes + (np.pi if spokes == 3 else 0)
        m.add(K.tube(np.array([c - ax * 0.02, c + r * (np.cos(a) * v * -1 + np.sin(a) * u)]), 0.011, 4), mat, "body")
    m.add(K.cyl(c - ax * 0.05, c + ax * 0.012, 0.05, 10, bevel=0.01), mat, "body")
    m.add(K.cyl(c - ax * 0.03, c - ax * 0.42, 0.028, 8), "trim", "body")


def dash(b, y_top, s0, s1, hw, style="round", wheel_x=0.36, burned=False):
    """Dashboard from the windscreen to s1; clocks before the driver, glove box, radio."""
    m, L = b.m, b.h.L
    z0, z1 = L / 2 - s0, L / 2 - s1
    if style == "round":
        o = K.outline([(z0, y_top - 0.42), (z1 + 0.10, y_top - 0.42, 0.03), (z1 + 0.02, y_top - 0.16, 0.05), (z1, y_top - 0.04, 0.05), (z1 + 0.10, y_top + 0.02, 0.05), (z0, y_top)], 0.0, 3)
    else:
        o = K.outline([(z0, y_top - 0.36), (z1 + 0.14, y_top - 0.36, 0.02), (z1 + 0.05, y_top - 0.20, 0.01), (z1 + 0.03, y_top - 0.02, 0.01), (z1 + 0.01, y_top + 0.01, 0.01), (z0, y_top)], 0.0, 2)
    m.add(_along_x(o, hw), "dash", "body", uv2=(0.45, 0.0), angle=40)
    m.add(K.box((wheel_x, y_top + 0.005, z1 + 0.10), (0.36, 0.10, 0.16), 0.03), "dash", "body", uv2=(0.45, 0.0))
    from car_trim import flat_decal
    flat_decal(m, (wheel_x, y_top - 0.035, z1 + 0.012), (1, 0, 0), (0, 1, 0), 0.30, 0.085, (0.0, 0.75, 0.375, 0.875), "lettering", off=0.003) if not burned else None
    m.add(K.box((0.0, y_top - 0.15, z1 + 0.035), (0.20, 0.13, 0.04), 0.01), "trim", "body")
    m.add(K.box((-0.40, y_top - 0.14, z1 + 0.035), (0.34, 0.12, 0.02), 0.012), "dash", "body", uv2=(0.6, 0.0))


def _along_x(o, hw):
    k = len(o)
    A = np.column_stack([np.full(k, hw), o[:, 1], o[:, 0]])
    B = A * [-1, 1, 1]
    m = K.grid([A, B], True, False, True)
    return m


def cabin(b, rows, dash_y, dash_s, wheel=(0.36, None), y_seat=0.42, burned=False, dash_style="round", steer_big=False, tunnel=True, liner=True):
    """rows = list of dicts {s, w, xs (seat centres) or bench True, h}. Floor, firewall, seats, dash, steering wheel."""
    m, d, h = b.m, b.d, b.h
    if m.level < 2:
        return
    L = h.L
    c0, c1 = d["cabin"]
    fl = d["floor"]
    hw = d.get("cabin_hw", 0.70)
    from car_kit import strip
    mk = lambda pts, out: strip(np.array(pts), out=np.array(out, float))
    z0, z1 = L / 2 - c0, L / 2 - c1
    n = 5
    zz = np.linspace(z0, z1, n)
    m.add(mk([[(hw, fl, z) for z in zz], [(0.12, fl, z) for z in zz], [(0.09, fl + (0.12 if tunnel else 0.0), z) for z in zz], [(-0.09, fl + (0.12 if tunnel else 0), z) for z in zz],
              [(-0.12, fl, z) for z in zz], [(-hw, fl, z) for z in zz]], (0, 1, 0)), "carpet", "body")
    top = float(h.belt(np.array([c0]))[0]) - 0.02
    m.add(mk([[(hw, fl, z0), (-hw, fl, z0)], [(hw, top, z0 + 0.02), (-hw, top, z0 + 0.02)]], (0, 0, -1)), "dash", "body", uv2=(0.2, 0.0))
    if d.get("bulkhead", True):
        t2 = d.get("shelf_y", float(h.belt(np.array([c1]))[0]) - 0.01)
        m.add(mk([[(hw, fl, z1), (-hw, fl, z1)], [(hw, t2, z1), (-hw, t2, z1)]], (0, 0, 1)), "dash", "body", uv2=(0.2, 0.0))
        if not h.two_box:  # shelf under the back window
            z2 = L / 2 - d["back"][0] + 0.02
            m.add(mk([[(hw, t2, z1), (-hw, t2, z1)], [(hw, t2, z2), (-hw, t2, z2)]], (0, 1, 0)), "carpet", "body")
    s1, s2 = dash_s
    dash(b, dash_y, s1, s2, hw - 0.01, dash_style, wheel[0], burned)
    ws = wheel[1] if wheel[1] is not None else s2 + 0.20
    steering(m, wheel[0], dash_y - 0.03, ws, L, mat="spring" if burned else "trim", big=steer_big, r=0.23 if steer_big else 0.19)
    for r in rows:
        put = bare_seat if burned else seat
        if r.get("bench"):
            if burned:
                put(m, 0.0, r["s"], L, r["w"], y_seat + r.get("dy", 0))
            else:
                put(m, 0.0, r["s"], L, r["w"], y_seat + r.get("dy", 0), r.get("head", False), True, r.get("h", 0.56))
        else:
            for x in r["xs"]:
                if burned:
                    put(m, x, r["s"], L, r["w"], y_seat + r.get("dy", 0))
                else:
                    put(m, x, r["s"], L, r["w"], y_seat + r.get("dy", 0), r.get("head", True), False, r.get("h", 0.60))
    if not burned:
        q = h.wind.at([(0.0, h.d["wind"][3] - 0.09)], -0.06)[0]
        m.add(K.box(q, (0.20, 0.055, 0.02), 0.01), "trim", "body")
    if burned:  # ash heap on the floor
        g = np.random.default_rng(4)
        for i in range(5):
            m.add(pad((g.uniform(-0.5, 0.5), fl + 0.03, g.uniform(z1 + 0.3, z0 - 0.3)), (g.uniform(0.3, 0.6), g.uniform(0.08, 0.2), g.uniform(0.3, 0.6)), 2.0, 2), "leaves", "body", uv2=(1.0, 0.0))


def underbody(b, frame=False, exhaust=1, tank=True, y=None, s0=0.25, s1=None, axle="beam"):
    """Floor pan from below, axles, exhaust, tank: hardly seen, but the car isn't hollow."""
    m, d, h = b.m, b.d, b.h
    L = h.L
    s1 = L - 0.25 if s1 is None else s1
    y = d.get("pan", d["floor"] - 0.04) if y is None else y
    hw = d.get("cabin_hw", 0.70)
    ar = d["arches"]
    # one closed sheet from sill to sill, narrower between the wheels: no light under the car but through the wheel wells
    e0, e1 = max(s0 - 0.1, 0.10), L - 0.10 if s1 > L - 0.4 else s1
    ss = sorted({e0, e1, (e0 + e1) / 2} | {round(v, 3) for a in ar for v in (a["s"] - a["r"], a["s"] - a["r"] - 0.02, a["s"] + a["r"], a["s"] + a["r"] + 0.02) if e0 < v < e1})
    rows = []
    for s in ss:
        q = np.array([s])
        yy = float(h.rocker(q)[0]) + 0.012
        w = float(h.S(q, np.array([yy]))[0]) - 0.012
        if any(abs(s - a["s"]) <= a["r"] + 0.001 for a in ar):
            w -= d.get("well", 0.30)
        w = min(w, float(h.plan(q)[0]) - 0.02)
        rows.append([(w, yy, L / 2 - s), (0.0, max(yy, y) if yy < y + 0.2 else y, L / 2 - s), (-w, yy, L / 2 - s)])
    m.add(strip(np.array(rows), out=(0, -1, 0)), "under", "body", cull=False, rust=0.5)
    if m.level < 2:
        return
    R = d["wheel"]["R"]
    t = d["wheel"]["track"]
    for i, a in enumerate(ar[:2]):
        z = L / 2 - a["s"]
        wy = a.get("wy", R)
        m.add(K.cyl((-t + 0.05, wy, z), (t - 0.05, wy, z), 0.04, 8), "under", "body", cull=False, rust=0.6)
        if i == 1 and frame:
            m.add(pad((0, wy, z), (0.30, 0.30, 0.32), 2.4, 2), "under", "body", cull=False)
    if frame:
        for sx in (-0.45, 0.45):
            m.add(K.box((sx, y - 0.07, 0), (0.07, 0.13, s1 - s0 - 0.2), 0.0), "under", "body", cull=False, rust=0.7)
    if exhaust and len(ar) > 1:
        z0, z1 = L / 2 - ar[0]["s"] - 0.6, L / 2 - s1 + 0.12
        for sx in ([-0.28] if exhaust == 1 else [-0.42, 0.42]):
            m.add(K.tube(K.bent([(sx * 0.6, y - 0.05, z0), (sx * 0.6, y - 0.05, z0 * 0.2 + z1 * 0.8 + 0.6), (sx * 1.6, y - 0.05, z1 + 0.35), (sx * 1.6, y - 0.07, z1 - 0.13)], 0.15, 2), 0.026, 7), "under", "body", cull=False, rust=0.9)
            m.add(K.cyl((sx * 1.1, y - 0.06, z1 + 1.35), (sx * 1.1, y - 0.06, z1 + 0.85), 0.085, 10, bevel=0.02), "under", "body", cull=False, rust=0.9)


def engine_bay(b, s0, s1, big=True):
    """Under an open hood: engine block, air filter, radiator, battery, hoses, inner fenders."""
    m, d, h = b.m, b.d, b.h
    if m.level < 1 or "hood" not in m.pose:
        return
    L = h.L
    ztop = float(h.belt(np.array([(s0 + s1) / 2]))[0])
    hw = d.get("bay_hw", 0.55)
    y0 = d["floor"] - 0.02
    z0, z1 = L / 2 - s0, L / 2 - s1
    wall = lambda pts, out: m.add(strip(np.array(pts, float), out=np.array(out, float)), "under", "body", cull=False, rust=0.4)
    e = 0.05
    ho = b.hood_poly
    n = 6
    ss = np.linspace(s0, s1, n)
    for sg in (1, -1):
        top = [(sg * (float(ho.intersection(LineString([(s, 0), (s, 2)])).length) + 0.0), float(h.belt(np.array([s]))[0]) - 0.03, L / 2 - s) for s in ss]
        wall([top, [(sg * hw, ztop - 0.22, L / 2 - s) for s in ss], [(sg * (hw - 0.03), y0, L / 2 - s) for s in ss]], (-sg, 0.3, 0))
    wall([[(0.8, ztop + 0.03, z1), (-0.8, ztop + 0.03, z1)], [(0.8, y0, z1), (-0.8, y0, z1)]], (0, 0, 1))
    wall([[(hw, y0, z0), (-hw, y0, z0)], [(hw, y0, z1), (-hw, y0, z1)]], (0, 1, 0))
    m.add(K.box((0, ztop - 0.27, z0 - 0.05), (hw * 1.5, 0.44, 0.05), 0.0), "grille", "body", lod=1)
    m.add(K.box((0, ztop - 0.05, z0 - 0.05), (hw * 1.55, 0.05, 0.07), 0.01), "engine", "body")
    c = V(0, ztop - 0.30, (z0 + z1) / 2 - 0.03)
    ln = min(0.62, abs(z0 - z1) * 0.6)
    m.add(K.box(c, (0.42, 0.34, ln), 0.03), "engine", "body", lod=1)
    if m.level < 2:
        return
    if big:  # V engine: slanted covers, round air filter
        for sg in (1, -1):
            R = K.rot(V(0, 0, 1), -sg * 35)
            m.add(K.box(c + V(sg * 0.20, 0.15, 0), (0.15, 0.09, ln * 0.95), 0.03, R), "steel", "body", rust=0.5)
        m.add(K.cyl(c + V(0, 0.19, 0.03), c + V(0, 0.27, 0.03), 0.17, 18, bevel=0.01), "engine", "body", uv2=(0.8, 0))
        m.add(K.cyl(c + V(0, 0.27, 0.03), c + V(0, 0.285, 0.03), 0.02, 6), "steel", "body")
    else:
        m.add(K.box(c + V(0, 0.20, 0), (0.24, 0.08, ln * 0.9), 0.03), "engine", "body", uv2=(0.8, 0))
        m.add(K.box(c + V(-0.24, 0.20, 0.0), (0.22, 0.12, 0.26), 0.03), "trim", "body")
    m.add(K.box((hw - 0.14, ztop - 0.17, z0 - 0.28), (0.17, 0.17, 0.24), 0.01), "trim", "body")
    m.add(K.box((-(hw - 0.13), ztop - 0.17, z1 + 0.25), (0.13, 0.15, 0.17), 0.03), "white", "body")
    m.add(K.cyl(c + V(0, 0.05, ln / 2), c + V(0, 0.05, ln / 2 + 0.03), 0.19, 16), "trim", "body")
    for sg, dx in ((1, 0.12), (-1, 0.20)):
        m.add(K.tube(K.curve([c + V(sg * 0.10, 0.12, ln / 2 - 0.05), c + V(sg * 0.2, 0.20, ln / 2 + 0.06), V(sg * dx * 1.6, ztop - 0.12, z0 - 0.08)], 7), 0.020, 6), "rubber", "body")
    m.add(K.tube(K.curve([c + V(0.2, 0.1, -ln / 3), c + V(0.35, 0.18, -ln / 2), V(hw - 0.05, ztop - 0.1, z1 + 0.02)], 7), 0.010, 5), "rubber", "body")


def trunk_well(b, y_floor=0.36, depth=None, spill=True):
    """Under an open trunk lid: well, spare wheel, junk."""
    m, d, h = b.m, b.d, b.h
    if m.level < 1 or "trunk" not in m.pose or h.two_box:
        return
    q = b.lid_poly.buffer(-0.015)
    L = h.L
    ring = np.asarray(q.exterior.coords)
    top = h.deck.at(ring, -0.02)
    bot = top.copy()
    bot[:, 1] = y_floor
    c = top.mean(0)
    m.add(strip([top, bot], out=np.stack([c - top, c - top]) * [1, 0, 1]), "under", "body", cull=False, rust=0.4)
    flo = Chart(lambda s, x: np.stack([x, np.full_like(x, y_floor), L / 2 - s], 1), (0, 1, 0))
    m.add(panel(q, flo, 0.5), "carpet", "body", cull=False)
    if m.level == 2 and spill:
        from car_trim import wheel
        w = d["wheel"]
        cx, cy = c[0] - 0.25, c[2]
        n0 = len(m.items)
        wheel(m, "body", (0, 0, 0), w["R"] * 0.96, w["w"] * 0.8, w["rim"], "steel", 1, segs=18)
        for it in m.items[n0:]:
            R = K.rot(V(0, 0, 1), 78)
            it[1] = it[1] @ R.T + V(cx, y_floor + 0.13, cy)
            it[4] = it[4] @ R.T
        m.add(K.box((c[0] + 0.38, y_floor + 0.10, cy + 0.05), (0.42, 0.18, 0.22), 0.02, K.rot(V(0, 1, 0), 14)), "trim", "body")
