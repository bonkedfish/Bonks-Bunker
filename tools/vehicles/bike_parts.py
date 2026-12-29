# bike_parts.py (D-223) - the pieces every motorcycle has: wheels, tyres, discs, calipers, forks, bars, levers, mirrors, lamps, chain, shocks, pegs, stand, plate.
# m = bike_model.Model, positions in metres in the bike's frame. Depends on: bike_kit.py.
import math
import numpy as np
from bike_kit import *
import bike_kit as K


def polar_uv(mesh, c, r):
    """UV = angle in turns, distance from the hub / r (discs, sprockets: the shader draws holes there)."""
    P, F, _ = mesh
    d = P - np.asarray(c, float)
    return P, F, np.stack([d[:, 1] / r, d[:, 2] / r], 1)


def bolt(m, at, axis, r=0.006, h=0.005, mat="steel", both=False, part=None):
    a = unit(axis)
    m.add(plate(circle((0, 0), r, 6) if K.Q > 0.5 else circle((0, 0), r, 5), h, at, a, None, r * 0.18, both=False), mat, 2, both=both, part=part)


def bolts(m, pts, axis, **k):
    for p in pts:
        bolt(m, p, axis, **k)


# --- wheels ---------------------------------------------------------------------------------------

def tyre(m, part, c, r, w, rim_r, style="street"):
    h = r - rim_r
    k = 1.0 if style != "sport" else 1.12
    half = [(0.0, 1.0), (0.45, 0.86), (0.40, 0.0)] if m.level == 0 else [(0.0, 1.0), (0.17, 0.988 if style != "touring" else 0.996), (0.33, 0.95 if style != "touring" else 0.975), (0.46, 0.86), (0.5, 0.68), (0.485, 0.42), (0.42, 0.16), (0.36, 0.0)]
    pr = [(x * w, rim_r + y * h) for x, y in half]
    prof = [(-x, y) for x, y in pr[::-1]] + pr[1:]
    prof += [(0.30 * w, rim_r - 0.006), (-0.30 * w, rim_r - 0.006), prof[0]] if m.level else [prof[0]]
    P, F, T = lathe(prof, c, X, {0: 130, 1: 72, 2: 84}[m.level])
    d = P - c
    rho = np.hypot(d[:, 1], d[:, 2])
    uv = np.stack([T[:, 0] * 2 * np.pi * r, d[:, 0]], 1)
    m.add((P, F, uv), "tyre", 0, uv2=np.stack([rho / r, np.full(len(P), {"street": 0.0, "touring": 1.0, "sport": 2.0, "knobby": 3.0}[style])], 1), part=part, angle=60)
    if style == "knobby" and m.level > 0:
        n = seg(44)
        rows = [(0.0, 0.024, 0.020, 0.0), (0.30, 0.020, 0.024, 0.5), (0.445, 0.014, 0.026, 0.0)] if m.level == 2 else [(0.2, 0.03, 0.03, 0.0)]
        if m.level == 1:
            n = 16
        for i in range(n):
            for (x, bw, bl, off) in rows:
                for s in ((1, -1) if x > 0 else (1,)):
                    a = 2 * np.pi * (i + off) / n
                    y = np.interp(x, [p[0] for p in half[:5]], [p[1] for p in half[:5]])
                    rr = rim_r + y * h
                    tilt = [0, 38, 68][[0.0, 0.30, 0.445].index(x)] if m.level == 2 else 20
                    b = box((0, 0.004, 0), (bw, 0.017, bl), 0.0, rot(Z, -s * tilt))
                    b = move(b, (s * x * w, rr, 0))
                    PP, FF, TT = turn(b, X, -math.degrees(a))
                    m.add((PP + c, FF, np.zeros((len(PP), 2))), "tyre", 1, uv2=np.tile([1.0, 4.0], (len(PP), 1)), part=part)


def wire_wheel(m, part, c, r, w, rim_r, rim_mat="chrome", hub_mat="alu", hub_r=0.045, hub_w=0.13, spokes=36, spoke_mat="chrome", drum=0.0):
    rw = w * 0.36
    prof = [(-rw, rim_r + 0.012), (-rw - 0.004, rim_r + 0.004), (-rw + 0.004, rim_r - 0.006), (-rw * 0.45, rim_r - 0.017), (rw * 0.45, rim_r - 0.017), (rw - 0.004, rim_r - 0.006),
            (rw + 0.004, rim_r + 0.004), (rw, rim_r + 0.012), (0, rim_r - 0.004)]
    m.add(lathe(prof + prof[:1], c, X, 68), rim_mat, 1, part=part)
    if m.level == 0:  # far: a dull disc instead of spokes
        m.add(plate(circle((0, 0), rim_r, 90), 0.004, c - X * 0.002, X), "case", 0, part=part)
        return
    hw = hub_w / 2
    hp = [(-hw, 0), (-hw, hub_r * 0.55), (-hw + 0.012, hub_r * 0.6), (-hw + 0.016, hub_r), (-hw + 0.022, hub_r), (-hw + 0.032, hub_r * 0.62), (hw - 0.032, hub_r * 0.62),
          (hw - 0.022, hub_r), (hw - 0.016, hub_r), (hw - 0.012, hub_r * 0.6), (hw, hub_r * 0.55), (hw, 0)]
    if drum > 0:
        hp = [(-hw, 0), (-hw, drum * 0.5), (-hw + 0.01, drum * 0.92), (-hw + 0.02, drum), (hw - 0.02, drum), (hw - 0.01, drum * 0.92), (hw, drum * 0.5), (hw, 0)]
    m.add(lathe(hp, c, X, 24), hub_mat, 0, part=part)
    n = spokes if m.level == 2 else (12 if m.level == 1 else 6)
    hr = (drum if drum > 0 else hub_r) * 0.96
    for i in range(n):
        s = 1 if i % 2 else -1
        a = 2 * np.pi * i / n
        lead = math.radians(48 if (i // 2) % 2 else -48) * (0.6 if drum else 1.0)
        p0 = c + V(s * (hw - 0.02), math.cos(a + lead) * hr, math.sin(a + lead) * hr)
        p1 = c + V(s * 0.008, math.cos(a) * (rim_r - 0.015), math.sin(a) * (rim_r - 0.015))
        q = K.Q
        K.Q = 1.0
        rr = 0.0021 if m.level == 2 else (0.004 if m.level == 1 else 0.008)
        m.add(tube([p0, p1], rr, 4 if m.level == 2 else 3, False), spoke_mat, 0, part=part)
        if m.level == 2:
            m.add(tube([p1 + (p0 - p1) * 0.012, p1 + (p0 - p1) * 0.10], 0.0034, 4, True), "alu", 2, part=part)
        K.Q = q


def cast_wheel(m, part, c, r, w, rim_r, mat="case", spokes=5, hub_r=0.05, hub_w=0.14, split=0.0, width=0.034, twist=0.0):
    rw = w * 0.40
    prof = [(-rw, rim_r + 0.012), (-rw - 0.005, rim_r + 0.003), (-rw + 0.004, rim_r - 0.010), (-rw * 0.6, rim_r - 0.026), (rw * 0.6, rim_r - 0.026), (rw - 0.004, rim_r - 0.010),
            (rw + 0.005, rim_r + 0.003), (rw, rim_r + 0.012), (0, rim_r - 0.006)]
    m.add(lathe(prof + prof[:1], c, X, 68), mat, 1, part=part)
    if m.level == 0:
        m.add(plate(circle((0, 0), rim_r, 90), 0.004, c - X * 0.002, X), "case", 0, part=part)
        return
    hw = hub_w / 2
    m.add(lathe([(-hw, 0), (-hw, hub_r * 0.7), (-hw + 0.01, hub_r * 0.8), (-hw * 0.5, hub_r), (hw * 0.5, hub_r), (hw - 0.01, hub_r * 0.8), (hw, hub_r * 0.7), (hw, 0)], c, X, 24), mat, 0, part=part)
    for i in range(spokes):
        a0 = 2 * np.pi * i / spokes
        for s in ((-1, 1) if split else (0,)):
            rows = []
            for f in np.linspace(0, 1, max(2, seg(6, 2))):
                rho = hub_r * 0.8 + (rim_r - 0.022 - hub_r * 0.8) * f
                a = a0 + s * split * f ** 0.9 + twist * f
                d, t = V(0, math.cos(a), math.sin(a)), V(0, -math.sin(a), math.cos(a))
                ww = width * (1.15 - 0.55 * math.sin(f * math.pi) * (1 if not split else 0.6)) * (1.0 if not split else 0.62)
                th = w * (0.62 - 0.22 * f) * 0.5
                o = outline([(-th / 2, -ww / 2), (th / 2, -ww / 2), (th / 2, ww / 2), (-th / 2, ww / 2)], min(ww, th) * 0.4, 2)
                rows.append([c + d * rho + X * p[0] + t * p[1] for p in o])
            m.add(grid(rows), mat, 0, part=part)
    m.add(tube([c + V(rw * 0.2, rim_r - 0.024, 0), c + V(rw * 0.6, rim_r - 0.055, 0)], 0.0035, 6), "plastic", 2, part=part)


def disc(m, part, c, r, x, inner=0.62, carrier="case", spider=5, floating=True):
    cc = c + V(x, 0, 0)
    t = 0.0045
    ring = plate(circle((0, 0), r, 56), t, cc - V(t / 2, 0, 0), X, Y, 0.0, [circle((0, 0), r * inner, 40)])
    m.add(polar_uv(ring, cc, r), "disc", 1, part=part)
    if m.level == 0:
        return
    for i in range(spider):
        a = 2 * np.pi * i / spider
        d, tt = V(0, math.cos(a), math.sin(a)), V(0, -math.sin(a), math.cos(a))
        o = [(-0.016, 0.02), (0.016, 0.02), (0.010, r * inner + 0.006), (-0.010, r * inner + 0.006)]
        m.add(plate(outline(o, 0.005, 2), 0.005, cc - X * 0.0025 - X * math.copysign(0.004, x), X, d, 0.001), carrier, 2, part=part)
        bolt(m, cc + d * (r * inner + 0.002) + X * math.copysign(0.002, x), X * math.copysign(1, x), 0.007, 0.004, part=part)
    m.add(plate(circle((0, 0), r * inner * 0.62, 20), 0.006, cc - X * 0.003 - X * math.copysign(0.005, x), X, Y, 0.001), carrier, 1, part=part)


def caliper(m, part, c, r, x, deg, mat="case", size=1.0, pots=2):
    """Brake caliper over the disc of radius r at angle deg (0 = up, + = back)."""
    a = math.radians(deg)
    d = V(0, math.cos(a), math.sin(a))
    tan = V(0, -math.sin(a), math.cos(a))
    at = c + d * (r - 0.018 * size) + V(x, 0, 0)
    L, H = 0.085 * size * (1 + 0.25 * (pots - 2)), 0.055 * size
    o = outline([(-L / 2, -H * 0.55), (L / 2, -H * 0.55), (L * 0.42, H * 0.5), (-L * 0.42, H * 0.5)], 0.012 * size, 4)
    for s in (-1, 1):
        th = 0.024 * size if s * x > 0 else 0.020 * size
        m.add(plate(o, th, at + X * s * 0.006, X * s, d, 0.004), mat, 1, part=part)
        if s * x > 0:
            for k in range(pots):
                q = at + X * s * (0.006 + th) + tan * ((k - (pots - 1) / 2) * 0.036 * size) - d * 0.004
                m.add(cyl(q, q + X * s * 0.004, 0.013 * size, 14, None, 0.0015), mat, 2, part=part)
            bolt(m, at + X * s * (0.006 + th) + d * H * 0.36, X * s, 0.005, 0.004, part=part)
    m.add(box(at + d * H * 0.36, (0.014, 0.014, L * 0.6), 0.002, np.stack([X, d, tan], 1)), mat, 2, part=part)
    return at + d * H * 0.5


def hose(m, pts, r=0.0042, mat="plastic", part=None, n=26, lod=2, sides=6):
    m.add(tube(curve(pts, seg(n, 4)), r, sides), mat, lod, part=part)


# --- front end ------------------------------------------------------------------------------------

class Front:
    """Where the front end is: u = up the fork, q = square to it (back), stem = the steering axis."""

    def __init__(self, axle, rake, offset, half, top):
        r = math.radians(rake)
        self.axle, self.half, self.top = np.asarray(axle, float), half, top
        self.u = V(0, math.cos(r), math.sin(r))
        self.q = V(0, -math.sin(r), math.cos(r))
        self.off = offset

    def leg(self, s, side=1, fore=0.0):
        return self.axle + self.u * s + self.q * fore + X * self.half * side

    def stem(self, s):
        return self.axle + self.u * s + self.q * self.off


def fork(m, f, low, tube_r=0.0205, slider_r=0.029, tube_mat="chrome", slider_mat="alu", usd=False, gaiter=None, clamp_low=0.52, clamp_mat="alu", cap_mat="chrome", lead=0.0):
    """Telescopic fork: tubes in the clamps (part steer), sliders with the wheel (part lower). low = top of the slider along the fork."""
    for s in (-1, 1):
        if usd:
            m.add(tube([f.leg(low, s), f.leg(f.top - 0.02, s)], [slider_r * 0.94, slider_r], 18), slider_mat, 0, part="steer")
            m.add(tube([f.leg(low - 0.004, s), f.leg(low + 0.014, s)], slider_r * 1.03, 18), "plastic", 1, part="steer")
            m.add(tube([f.leg(0.04, s), f.leg(low + 0.10, s)], tube_r, 16), tube_mat, 0, part="lower")
            foot = [f.leg(-0.028, s, 0.0), f.leg(0.0, s), f.leg(0.05, s), f.leg(0.09, s)]
            m.add(tube(foot, [0.020, 0.027, 0.026, 0.0225], 14), "case", 0, part="lower")
        else:
            m.add(tube([f.leg(low - 0.05, s), f.leg(f.top, s)], tube_r, 16), tube_mat, 0, part="steer")
            p = [f.leg(-0.030, s), f.leg(-0.012, s), f.leg(0.03, s), f.leg(0.07, s), f.leg(low - 0.035, s), f.leg(low - 0.03, s), f.leg(low, s)]
            K_r = [slider_r * 0.66, slider_r * 0.86, slider_r * 0.95, slider_r * 0.9, slider_r * 0.93, slider_r * 1.10, slider_r * 1.08]
            m.add(tube(p, K_r, 16), slider_mat, 0, part="lower")
            if gaiter:
                n = 11
                pts, rr = [], []
                a, b = low - 0.005, gaiter
                for i in range(n * 2 + 1):
                    pts.append(f.leg(a + (b - a) * i / (2 * n), s))
                    rr.append(slider_r * (1.32 if i % 2 else 1.02) * (1.0 - 0.10 * i / (2 * n)))
                if m.level < 2:
                    pts, rr = [pts[0], pts[-1]], [slider_r * 1.2, slider_r * 1.1]
                m.add(tube(pts, rr, 16), "plastic", 0, part="steer", angle=25)
            else:
                m.add(tube([f.leg(low - 0.002, s), f.leg(low + 0.010, s)], [slider_r * 0.98, slider_r * 0.86], 14), "plastic", 2, part="lower")
        m.add(tube([f.leg(f.top - 0.004, s), f.leg(f.top + 0.010, s)], [tube_r * 0.95 if not usd else slider_r * 0.9, tube_r * 0.7], 12), cap_mat, 1, part="steer")
        bolt(m, f.leg(f.top + 0.009, s), f.u, 0.009, 0.007, part="steer")
        m.add(cyl(f.leg(0, s) + X * s * 0.018, f.leg(0, s) + X * s * 0.034, 0.013, 6, None, 0.002), "steel", 1, part="lower")
    m.add(cyl(f.leg(0, -1), f.leg(0, 1), 0.011, 10), "steel", 1, part="lower")
    h = f.half
    for i, (at, th) in enumerate(((f.top - 0.032, 0.026), (clamp_low, 0.034))):
        rr = (slider_r if usd else tube_r) + 0.012
        o = outline([(-h - rr, -rr, rr), (h + rr, -rr, rr), (h + rr, rr, rr * 0.8), (0.035, f.off + 0.028, 0.02), (-0.035, f.off + 0.028, 0.02), (-h - rr, rr, rr * 0.8)], 0, 4)
        m.add(plate(o * [-1, 1] if False else o, th, f.axle + f.u * at, f.u, f.q, 0.003), clamp_mat, 1, part="steer")
    m.add(cyl(f.stem(clamp_low), f.stem(f.top + 0.002), 0.019, 12), "steel", 1, part="steer")
    m.add(plate(circle((0, 0), 0.016, 6), 0.012, f.stem(f.top - 0.006), f.u, f.q, 0.002), "chrome", 2, part="steer")


def head_tube(m, f, lo=0.56, hi=None, mat="frame", r=0.03):
    hi = f.top - 0.04 if hi is None else hi
    m.add(cyl(f.stem(lo), f.stem(hi), r, 18, None, 0.003), mat, 1, part="body")


def bar(m, path, r=0.0111, mat="frame", part="steer", sides=12, fillet=0.05):
    m.add(tube(bent(path, fillet, 5), r, sides), mat, 0, part=part)


def controls(m, end, inward, up, lever_mat="alu", grip_mat="plastic", grip_len=0.125, perch_mat="case", ends="chrome", lever_len=0.165, reservoir="round", ball=True, fwd=None):
    """Grips, throttle, levers, switches at both bar ends. end = right bar end, inward = direction from it toward the middle. Returns the grip middle (right)."""
    out = {}
    for s in (1, -1):
        flip = V(s, 1, 1)
        e, i, u = np.asarray(end) * flip, unit(inward) * flip, unit(np.asarray(up) * flip)
        fw = unit(np.cross(u, i)) * (1.0)
        if fw[2] > 0:
            fw = -fw
        mid = e + i * (grip_len * 0.5)
        rows = []
        n = 11
        for k in range(n * 2 + 1):
            f = k / (2 * n)
            rows.append((e + i * (0.004 + (grip_len - 0.008) * f), 0.0165 if k % 2 else 0.0153))
        if m.level < 2:
            rows = [rows[0], rows[-1]]
        m.add(tube([p for p, _ in rows], [r for _, r in rows], 14), grip_mat, 0, part="steer", angle=20)
        m.add(tube([e + i * (grip_len - 0.006), e + i * (grip_len + 0.002)], 0.022, 16), grip_mat, 2, part="steer")
        m.add(cyl(e + i * 0.004, e - i * 0.018, 0.0135, 12, 0.012, 0.003), ends, 2, part="steer")
        # switch block, perch, master cylinder / clutch perch
        b = np.stack([i, u, fw], 1)
        m.add(box(e + i * (grip_len + 0.022), (0.034, 0.038, 0.034), 0.008, b, 0.004), "plastic", 1, part="steer")
        for k in range(2):
            m.add(box(e + i * (grip_len + 0.022) + u * (0.008 - 0.016 * k) - fw * 0.019, (0.012, 0.007, 0.006), 0.002, b), "red" if s > 0 and k == 0 else "alu", 2, part="steer")
        pv = e + i * (grip_len + 0.052)
        m.add(box(pv + fw * 0.006, (0.026, 0.032, 0.040), 0.006, b, 0.003), perch_mat, 1, part="steer")
        hinge = pv + fw * 0.030 - i * 0.004
        if s > 0:
            if reservoir == "round":
                q = pv + u * 0.034 + fw * 0.012
                m.add(cyl(pv + fw * 0.012 + u * 0.012, q, 0.008, 8), perch_mat, 2, part="steer")
                m.add(cyl(q, q + u * 0.036, 0.019, 16, None, 0.003), "plastic", 1, part="steer")
                m.add(cyl(q + u * 0.036, q + u * 0.042, 0.0195, 16, None, 0.002), perch_mat, 2, part="steer")
            else:
                m.add(box(pv + u * 0.026 + fw * 0.010 + i * 0.012, (0.062, 0.026, 0.040), 0.006, b, 0.003), perch_mat, 1, part="steer")
                m.add(box(pv + u * 0.041 + fw * 0.010 + i * 0.012, (0.064, 0.004, 0.042), 0.006, b, 0.001), "chrome", 2, part="steer")
        # the lever: from the hinge outward in front of the grip
        part = "lever_r" if s > 0 else "lever_l"
        pts = [hinge + i * 0.012, hinge - i * 0.018 + fw * 0.006, hinge - i * 0.06 + fw * 0.013 - u * 0.004, hinge - i * (lever_len - 0.03) + fw * 0.004 - u * 0.008, hinge - i * lever_len + fw * 0.007 - u * 0.009]
        path = curve(pts, seg(14, 3))
        m.add(tube(path, [0.0085, 0.0085, 0.007, 0.0055, 0.0052], 10, True, 0.62, u), lever_mat, 1, part=part)
        if ball:
            m.add(lathe([(-0.008, 0), (-0.006, 0.005), (0, 0.008), (0.006, 0.005), (0.008, 0)], path[-1], i, 10), lever_mat, 2, part=part)
        m.add(cyl(hinge - u * 0.012, hinge + u * 0.012, 0.0075, 10), "steel", 2, part="steer")
        key = "r" if s > 0 else "l"
        out["grip_" + key], out["hinge_" + key], out["leveraxis_" + key] = mid, hinge, u * s
        out["lever_mid_" + key] = path[len(path) * 2 // 3]
        out["perch_" + key] = pv + fw * 0.012
        out["bar_dir_" + key] = -i
        out["bar_up_" + key] = u
    return out


def mirror_pair(m, base, tip, r=0.05, kind="round", mat="chrome", part="steer", stalk=0.005, w=0.075, h=0.05):
    for s in (1, -1):
        fl = V(s, 1, 1)
        b, t = np.asarray(base) * fl, np.asarray(tip) * fl
        m.add(tube(curve([b, b + (t - b) * V(0.35, 0.6, 0.3), t], seg(10, 2)), stalk, 8), mat, 0, part=part)
        ax = unit(V(-0.12 * s, 0.10, 1.0))
        o = circle((0, 0), r, 22) if kind == "round" else outline([(-w, -h * 0.8), (w * 0.9, -h), (w, h * 0.9), (-w * 0.8, h)], min(w, h) * 0.6, 5)
        if s < 0:
            o = (o * [-1, 1])[::-1]
        back = [o * k for k in (1.0, 0.97, 0.80, 0.45)]
        u = np.cross(Y, ax)
        v = np.cross(ax, u)
        rows = [[t + u * p[0] + v * p[1] + ax * d for p in q] for q, d in zip([o * 0.96] + back, (0.0105, 0.010, 0.0, -0.016, -0.026))]
        m.add(grid(rows), mat, 0, part=part, angle=50)
        gl = [[t + u * p[0] + v * p[1] + ax * d for p in q] for q, d in ((o * 0.9, 0.0085), (o * 0.9, 0.0112))]
        m.add(grid(gl), "disc", 1, part=part, uv2=np.tile([0.5, 9.0], (len(grid(gl)[0]), 1)))


def round_lamp(m, c, r, depth, part, shell="chrome", ax=(0, 0, -1), rim="chrome", brackets=None):
    a = unit(ax)
    c = np.asarray(c, float)
    m.add(lathe([(-depth, 0), (-depth * 0.97, r * 0.35), (-depth * 0.75, r * 0.72), (-depth * 0.4, r * 0.93), (0, r), (0.004, r)] + [(0.004, 0)], c, a, 32), shell, 0, part=part)
    m.add(lathe([(-0.008, r * 1.0), (-0.006, r * 1.05), (0.008, r * 1.05), (0.013, r * 0.99), (0.010, r * 0.93), (-0.004, r * 0.93), (-0.008, r * 1.0)], c, a, 32), rim, 1, part=part)
    lens(m, c + a * 0.005, a, r * 0.94, part)


def lens(m, c, a, r, part, mat="lamp", bulge=0.012, sides=28):
    P, F, T = lathe([(-0.006, 0), (-0.006, r), (0, r), (bulge * 0.5, r * 0.75), (bulge * 0.85, r * 0.4), (bulge, 0)], c, a, sides)
    u, v, _ = frame_of(a)
    d = P - np.asarray(c)
    m.add((P, F, np.stack([d @ u / r, d @ v / r], 1)), mat, 0, part=part, angle=60)


def panel_lamp(m, g, thick, part, mat, r=0.1):
    P, F, T = g
    m.add((P, F, T * 2 - 1), mat, 0, part=part)


def blinker(m, at, side, part, stalk=0.045, r=0.024, shell="plastic", fore=1):
    d = X * side
    at = np.asarray(at, float)
    m.add(tube([at, at + d * stalk], 0.0055, 8), "plastic" if shell == "plastic" else shell, 1, part=part)
    c = at + d * (stalk + r * 0.7)
    a = V(0, 0, -fore)
    m.add(lathe([(-0.030, 0), (-0.028, r * 0.5), (-0.012, r * 0.95), (0.006, r), (0.006, 0)], c, a, 16), shell, 1, part=part)
    lens(m, c + a * 0.008, a, r * 0.93, part, "amber", 0.010, 16)


def gauge(m, c, r, up_axis, face_cell, part="steer", mat="chrome", depth=0.05, needle="needle_a", top=None):
    a = unit(up_axis)
    c = np.asarray(c, float)
    m.add(lathe([(-depth, 0), (-depth, r * 0.75), (-depth * 0.7, r * 0.92), (0.0, r), (0.004, r * 0.97), (0.0, r * 0.90), (-0.006, r * 0.88), (-0.006, 0)], c, a, 26), mat, 0, part=part)
    fw = V(0, 0, -1) if top is None else np.asarray(top, float)
    v = unit(fw - a * (fw @ a))
    u = np.cross(v, a)
    P, F, T = plate(circle((0, 0), r * 0.90, 26), 0.002, c - a * 0.006, a, v)
    d = P - c
    face = d @ a > -0.0045
    uv2 = np.stack([0.5 + d @ u / (r * 1.9), 0.5 - d @ v / (r * 1.9)], 1)
    m.add((P, F, uv2 * 1.0), "gauge", 1, face_cell, uv2=uv2, part=part)
    if needle and m.level == 2:
        o = np.array([(-0.0016, -r * 0.18), (0.0016, -r * 0.18), (0.0007, r * 0.70), (-0.0007, r * 0.70)])
        K.Q, q = 1.0, K.Q
        m.add(plate(o, 0.0012, c - a * 0.0025, a, v), "red", 2, part=needle, uv2=np.tile([0.5, 7.0], (99, 1))[:len(plate(o, 0.0012, c, a, v)[0])])
        m.add(cyl(c - a * 0.003, c + a * 0.0002, r * 0.10, 10), "plastic", 2, part=needle)
        K.Q = q
    return {"at": c, "axis": a, "up": v}


# --- rear end ---------------------------------------------------------------------------------------

def spring_shock(m, a, b, r=0.030, wire=0.0055, turns=8, mat="chrome", body="case", part="body", cover=False, spring_from=0.12, spring_to=0.86, can=None):
    a, b = np.asarray(a, float), np.asarray(b, float)  # a = top
    d = b - a
    L = np.linalg.norm(d)
    u, v, w = frame_of(d)
    m.add(tube([a, b], r * 0.36, 10), "chrome", 0, part=part)
    m.add(tube([a + d * 0.06, a + d * 0.55], r * 0.62, 14), body, 1, part=part)
    for t0, t1 in ((spring_from - 0.03, spring_from), (spring_to, spring_to + 0.03)):
        m.add(tube([a + d * t0, a + d * t1], r * 1.12, 18), body, 1, part=part)
    if m.level == 2:
        n = turns * 12
        s = np.linspace(0, 1, n + 1)
        ph = s * turns * 2 * np.pi
        pts = a + d * (spring_from + (spring_to - spring_from) * s)[:, None] + r * (np.cos(ph)[:, None] * u + np.sin(ph)[:, None] * v)
        m.add(tube(pts, wire, 6), mat, 2, part=part)
    else:
        m.add(tube([a + d * spring_from, a + d * spring_to], r * 0.98, 12), mat, 0, part=part)
    if cover:
        m.add(tube([a + d * 0.02, a + d * 0.52], [r * 1.05, r * 1.25], 20), mat, 1, part=part)
    for p in (a, b):
        m.add(cyl(p - X * 0.017, p + X * 0.017, 0.016, 14, None, 0.002), body, 2, part=part)
    if can is not None:
        c = np.asarray(can, float)
        m.add(cyl(c, c + unit(d) * L * 0.42, 0.019, 14, None, 0.004), "gold", 1, part=part)


def teeth(n, r, depth=0.006):
    p = []
    for i in range(n):
        for f, rr in ((0.0, r - depth), (0.22, r - depth), (0.42, r), (0.58, r), (0.80, r - depth)):
            a = 2 * np.pi * (i + f) / n
            p.append((rr * math.cos(a), rr * math.sin(a)))
    return np.array(p)


def chain_drive(m, front, rear, r1, r2, x, mat="chain", teeth1=14, teeth2=42, guard="plastic", belt=False, spro_mat="steel"):
    """Sprockets and chain (or belt). The rear sprocket turns with the wheel, the chain sits on the swingarm (the shader runs it)."""
    if m.level == 0:
        return
    front, rear = np.asarray(front, float) * V(0, 1, 1) + X * x, np.asarray(rear, float) * V(0, 1, 1) + X * x
    if m.level == 2:
        holes = [circle((r2 * 0.64 * math.cos(a), r2 * 0.64 * math.sin(a)), r2 * 0.15, 10) for a in np.arange(6) * np.pi / 3 + 0.2] + [circle((0, 0), r2 * 0.30, 16)]
        m.add(plate(teeth(teeth2, r2 + 0.004) if not belt else circle((0, 0), r2, 48), 0.006 if not belt else 0.03, rear - X * (0.003 if not belt else 0.015), X, Y, 0.0, holes), spro_mat, 2, part="rwheel")
        m.add(plate(teeth(teeth1, r1 + 0.004) if not belt else circle((0, 0), r1, 24), 0.007, front - X * 0.0035, X, Y), "steel", 2, part="swing")
        for i in range(6):
            a = i * np.pi / 3 + np.pi / 6
            bolt(m, rear + V(0, math.cos(a), math.sin(a)) * r2 * 0.42 - X * 0.003, -X * 1.0 if x < 0 else X, 0.0075, 0.007, part="rwheel")
    else:
        m.add(plate(circle((0, 0), r2, 20), 0.008, rear - X * 0.004, X), spro_mat, 1, part="rwheel")
    # loop: over the top, round the back, under, round the front
    d = rear - front
    L = np.linalg.norm(d)
    base = math.atan2(d[1], d[2])
    k = math.asin((r2 - r1) / L)
    pts = []
    n2, n1 = seg(22, 5), seg(12, 4)
    for t in np.linspace(np.pi / 2 + k, -np.pi / 2 - k, n2):
        pts.append(rear + r2 * V(0, math.sin(t + base) , math.cos(t + base)))
    for t in np.linspace(-np.pi / 2 - k, -3 * np.pi / 2 + k, n1):
        pts.append(front + r1 * V(0, math.sin(t + base), math.cos(t + base)))
    pts = np.array(pts)
    lower0, lower1 = pts[n2 - 1], pts[n2]
    slack = [lower0 + (lower1 - lower0) * f - Y * 0.012 * math.sin(f * math.pi) for f in np.linspace(0, 1, seg(8, 3))[1:-1]]
    pts = np.vstack([pts[:n2], slack, pts[n2:]]) if not belt else pts
    c = pts.mean(0)
    w, h = (0.017, 0.0145) if not belt else (0.028, 0.006)
    P2 = np.vstack([pts, pts[:1]])
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P2, axis=0), axis=1))]
    tan = np.roll(pts, -1, 0) - np.roll(pts, 1, 0)
    rows, uv = [], []
    for i in range(len(P2)):
        t = unit(tan[i % len(pts)])
        nrm = np.cross(t, X)
        p = P2[i]
        rows.append([p + X * a + nrm * b for a, b in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))])
        uv.append([(s[i], q) for q in (0, 1, 1.0001, 2)])
    P, F, T = grid(rows, True, False, False, np.array(uv))
    m.add((P, F, T), mat if not belt else "plastic", 0, part="swing", uv2=np.stack([P[:, 0] - x, np.zeros(len(P))], 1))
    return front, rear


def swingarm(m, pivot, axle, half_p, half_a, mat="alu", w=0.03, h=0.055, h_end=0.04, brace=True, taper=1.0, kind="box", drop=0.0):
    pivot, axle = np.asarray(pivot, float), np.asarray(axle, float)
    for s in (1, -1):
        rows = []
        for f in np.linspace(0, 1, seg(9, 3)):
            p = pivot + (axle - pivot) * f + X * s * (half_p + (half_a - half_p) * min(1, f * 1.5) ** 1.3) - Y * drop * math.sin(f * math.pi)
            hh = h * (1.05 - 0.25 * f) if f < 0.93 else h_end
            ww = w * (1 - 0.15 * f)
            if kind == "box":
                o = outline([(-ww / 2, -hh / 2), (ww / 2, -hh / 2), (ww / 2, hh / 2), (-ww / 2, hh / 2)], 0.008, 3)
            else:
                o = circle((0, 0), ww * 0.5, 14)
            rows.append([p + X * q[0] + Y * q[1] for q in o])
        m.add(grid(rows), mat, 0, part="swing")
        e = axle + X * s * half_a
        m.add(plate(outline([(-0.045, -h_end * 0.62), (0.055, -h_end * 0.62), (0.055, h_end * 0.62), (-0.045, h_end * 0.62)], 0.012, 3), w * 0.8, e - X * w * 0.4 * s, X * s, Y, 0.002), mat, 1, part="swing")
        m.add(cyl(e + X * s * w * 0.4, e + X * s * (w * 0.4 + 0.014), 0.017, 6, None, 0.003), "steel", 1, part="swing")
        bolt(m, e + X * s * w * 0.3 + Z * 0.056, Z, 0.006, 0.012, part="swing")
    m.add(cyl(axle - X * half_a, axle + X * half_a, 0.010, 10), "steel", 1, part="swing")
    m.add(cyl(pivot - X * (half_p + w * 0.5), pivot + X * (half_p + w * 0.5), h * 0.52, 18, None, 0.003), mat, 0, part="swing")
    if brace:
        z = pivot + (axle - pivot) * 0.20
        m.add(box(z, (half_p * 2, h * 0.8, 0.05), 0.012, None, 0.004), mat, 1, part="swing")


def peg(m, at, side, mat="steel", rubber=True, part="body", length=0.085, bracket=None):
    at = np.asarray(at, float) * V(side, 1, 1)
    d = X * side
    if rubber:
        m.add(tube([at - d * length * 0.5, at + d * length * 0.5], 0.0125, 10, True, 0.85, Y), "plastic", 0, part=part)
        m.add(cyl(at + d * length * 0.5, at + d * (length * 0.5 + 0.006), 0.013, 10, None, 0.002), mat, 2, part=part)
    else:
        b = box(at, (length, 0.012, 0.045), 0.008)
        m.add(b, mat, 0, part=part)
        for k in np.linspace(-0.42, 0.42, 6):
            for z in (-0.019, 0.019):
                m.add(cyl(at + d * length * k + Z * z + Y * 0.004, at + d * length * k + Z * z + Y * 0.012, 0.0035, 5, 0.0015), mat, 2, part=part)
    if bracket is not None:
        br = np.asarray(bracket, float) * V(side, 1, 1)
        m.add(tube([br, at - d * length * 0.5], 0.0085, 8), mat, 1, part=part)
        m.add(cyl(at - d * (length * 0.5 + 0.012), at - d * (length * 0.5 - 0.006), 0.013, 10), mat, 2, part=part)


def pedal(m, pivot, tip, side, mat="alu", folding=True, part="body", w=0.011):
    pv, tp = np.asarray(pivot, float) * V(side, 1, 1), np.asarray(tip, float) * V(side, 1, 1)
    mid = (pv + tp) / 2 - Y * 0.012
    m.add(tube(curve([pv, mid, tp - X * side * 0.03], seg(9, 2)), [w * 0.75, w * 0.55, w * 0.5], 8, True, 1.0), mat, 1, part=part)
    m.add(cyl(pv - X * 0.012, pv + X * 0.012, 0.014, 12, None, 0.002), mat, 2, part=part)
    if folding:
        m.add(tube([tp - X * side * 0.032, tp + X * side * 0.018], 0.0095, 10), "plastic", 1, part=part)
    else:
        m.add(box(tp, (0.055, 0.010, 0.040), 0.008), mat, 1, part=part)


def side_stand(m, pivot, foot, mat="frame"):
    """Kickstand folded down (its own part, turned up when ridden)."""
    pv, f = np.asarray(pivot, float), np.asarray(foot, float)
    m.add(tube(curve([pv, pv + (f - pv) * V(0.35, 0.5, 0.55), f], seg(8, 2)), [0.012, 0.011, 0.010], 10), mat, 0, part="stand")
    m.add(box(f + Y * 0.004, (0.055, 0.008, 0.042), 0.014), mat, 1, part="stand")
    m.add(cyl(pv - X * 0.014, pv + X * 0.014, 0.013, 10), "steel", 2, part="stand")
    if m.level == 2:
        a, b = pv + V(0.018, 0.03, 0.03), pv + (f - pv) * 0.45 + X * 0.012
        n = 90
        s = np.linspace(0, 1, n)
        m.add(tube(a + (b - a) * s[:, None] + 0.0065 * np.stack([np.cos(s * 90), np.sin(s * 90), 0 * s], 1), 0.0016, 3), "steel", 2, part="stand")


def number_plate(m, c, w, h, tilt, part="body", cell=3, holder=True):
    c = np.asarray(c, float)
    a = rot(X, -tilt) @ V(0, 0, 1)
    v = rot(X, -tilt) @ V(0, 1, 0)
    o = outline([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], 0.010, 3)
    P, F, T = plate(o, 0.0015, c, a, v)
    u = np.cross(v, a)
    d = P - c
    m.add((P, F, T), "decal", 0, cell, uv2=np.stack([0.5 + d @ u / w * 0.96, 0.5 - d @ v / h * 0.96], 1), part=part)
    if holder:
        m.add(plate(outline([(-w * 0.52, -h * 0.4), (w * 0.52, -h * 0.4), (w * 0.52, h * 0.56), (-w * 0.52, h * 0.56)], 0.012, 3), 0.004, c - a * 0.005, a, v), "plastic", 1, part=part)


def tail_lamp(m, c, w, h, d, part="body", ax=(0, 0, 1), shell="chrome", r=None, up=(0, 1, 0)):
    c, a = np.asarray(c, float), unit(ax)
    o = outline([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], r if r is not None else h * 0.4, 5)
    if shell:
        m.add(plate(o * 1.06, d * 0.6, c - a * d * 0.6, a, up, 0.003), shell, 0, part=part)
    P, F, T = plate(o, d * 0.55, c, a, up, min(0.006, h * 0.2))
    m.add((P, F, T / max(w, h) * 2), "red", 0, part=part)


def silencer(m, path, r, mat="pipe", cap="case", end=0.75, sides=20, squash=1.0, up=None, band="steel", lod=0):
    """Muffler body along a path with a cap, a dark outlet and a strap."""
    p = np.asarray(path, float)
    m.add(tube(p, r, sides, True, squash, up), mat, lod)
    t = unit(p[-1] - p[-2])
    last = r[-1] if hasattr(r, "__len__") else r
    m.add(tube([p[-1] - t * 0.004, p[-1] + t * 0.014, p[-1] + t * 0.026], [last * 1.02, last * 1.0, last * 0.72], sides, True, squash, up), cap, 1)
    m.add(tube([p[-1] + t * 0.018, p[-1] + t * 0.040], last * 0.42 * end / 0.75, 12), "steel", 1, heat=1.0)
    m.add(tube([p[-1] + t * 0.0395, p[-1] + t * 0.0405], last * 0.36 * end / 0.75, 12), "grille", 2)
    return p[-1] + t * 0.04
