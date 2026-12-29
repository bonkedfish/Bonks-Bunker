# gear.py (D-227) - the railway itself: ties with their plates and spikes, crossing panels, gates, flashers, crossbucks, signals, cabinets, poles, mileposts, switch stands, bumpers.
# y = 0 is the top of the rail for what lies in the track (ties, panels, switch gear), the ground for what stands beside it. Depends on: rail_model.py.
from rail_model import *


def tie_concrete(level):
    m = Model(level)
    y = -0.172
    if level == 2:
        s = [(-1.30, 0.115, 0.205), (-0.98, 0.115, 0.215), (-0.55, 0.112, 0.215), (-0.30, 0.095, 0.185), (0.30, 0.095, 0.185), (0.55, 0.112, 0.215), (0.98, 0.115, 0.215), (1.30, 0.115, 0.205)]
        rows = [[V(x, y - 0.2, -w - 0.015), V(x, y - 0.03, -w), V(x, y - (0.215 - h), -w + 0.028), V(x, y - (0.215 - h), w - 0.028), V(x, y - 0.03, w), V(x, y - 0.2, w + 0.015)] for x, w, h in s]
        m.add(K.grid(rows, True, False, True), "concrete", small=False, rust=lambda P: np.clip(1 - np.abs(np.abs(P[:, 0]) - 0.7525) / 0.22, 0, 1))
        for g in (-1, 1):
            m.add(box(V(g * 0.7525, y + 0.006, 0), (0.18, 0.012, 0.17)), "rubber")
            for e in (-1, 1):  # spring clip and its shoulder
                c = V(g * 0.7525 + e * 0.105, y + 0.02, 0)
                m.add(box(c, (0.035, 0.05, 0.09), 0.008), "rust")
                m.add(tube([c + V(e * 0.02, 0.0, 0.055), c + V(e * 0.03, 0.03, 0.02), c + V(-e * 0.04, 0.032, 0.03), c + V(-e * 0.045, 0.028, -0.03), c + V(e * 0.03, 0.03, -0.02), c + V(e * 0.02, 0.0, -0.055)], 0.0085, 5), "rust")
    else:
        m.add(box(V(0, y - 0.08, 0), (2.6, 0.18, 0.22)), "concrete", small=False)
    return m


def tie_wood(level, plates=True):
    m = Model(level)
    y = -0.172
    P, F, T = box(V(0, y - 0.09, 0), (2.59, 0.18, 0.23), 0.012 if level == 2 else 0.0)
    m.add((P, F, np.column_stack([P[:, 0], P[:, 2] * 0.5 + P[:, 1]])), "timber", small=False)
    if level == 2 and plates:
        for g in (-1, 1):
            m.add(box(V(g * 0.765, y + 0.008, 0), (0.33, 0.016, 0.195)), "rust")
            for e, z in ((-1, 0.055), (1, -0.055), (1, 0.06)):
                c = V(g * 0.7525 + e * 0.092, y + 0.03, z)
                m.add(box(c, (0.038, 0.022, 0.032)), "rust")
    return m


def joint(level):
    """Bars bolted over a rail joint, both rails."""
    m = Model(level)
    for g in (-1, 1):
        for e in (-1, 1):
            m.add(box(V(g * 0.7525 + e * 0.033, -0.085, 0), (0.032, 0.095, 0.60), 0.0), "rust", small=False)
            for i in range(4):
                z = -0.225 + 0.15 * i
                m.add(cyl(V(g * 0.7525 + e * 0.045, -0.085, z), V(g * 0.7525 + e * 0.075, -0.085, z), 0.017, 6), "rust", lod=2)
    return m


def panel(level, kind="concrete"):
    """One 2.44 m length of crossing: between the rails and a strip outside each. The top is the top of the rail."""
    m = Model(level)
    L = 2.42
    t = -0.004
    if kind == "timber":
        for x0, x1 in ((-0.655, 0.655), (-1.36, -0.80), (0.80, 1.36)):
            n = int(round((x1 - x0) / 0.225))
            w = (x1 - x0) / n
            for i in range(n):
                x = x0 + (i + 0.5) * w
                dy = -0.006 * ((i * 7) % 3)
                P, F, T = box(V(x, t - 0.08 + dy, 0.01 * ((i * 5) % 3 - 1)), (w - 0.014, 0.16, L), 0.012 if level == 2 else 0.0)
                m.add((P, F, np.column_stack([P[:, 2] + i * 1.3, P[:, 0] * 0.6])), "timber", small=False)
                if level == 2:
                    for z in (-0.95, 0.0, 0.95):
                        m.add(cyl(V(x, t + dy - 0.003, z), V(x, t + dy + 0.003, z), 0.022, 8), "rust")
    else:
        mat = "panel" if kind == "concrete" else "rubber"
        for x0, x1 in ((-0.660, 0.660), (-1.42, -0.795), (0.795, 1.42)):
            c = (x0 + x1) / 2
            m.add(box(V(c, t - 0.09, 0), (x1 - x0, 0.18, L), 0.018 if level == 2 else 0.0, None, 0.010 if level == 2 else 0.0), mat, small=False)
            if level == 2:
                for e in (x0 + 0.012, x1 - 0.012):
                    m.add(box(V(e, t - 0.02, 0), (0.026, 0.05, L - 0.02)), "rust", small=False)
                if kind != "concrete":
                    for i in range(int((x1 - x0) / 0.11)):
                        m.add(box(V(x0 + 0.06 + i * 0.11, t + 0.002, 0), (0.05, 0.008, L - 0.06)), "rubber", small=False)
                for z in (-0.8, 0.8):
                    m.add(cyl(V(c, t - 0.006, z), V(c, t + 0.001, z), 0.035, 8), "rust")
    return m


def flasher_pair(m, y, z, d):
    """Two red lamps with hoods and black backgrounds on a cross arm, looking to d * z."""
    m.add(cyl(V(-0.42, y, z), V(0.42, y, z), 0.028, 8), "alu", small=False)
    for s in (-1, 1):
        c = V(s * 0.38, y, z + d * 0.10)
        m.add(cyl(c - V(0, 0, d * 0.10), c, 0.11, 12, bevel=0.02), "rubber", small=False)
        m.add(cyl(c, c + V(0, 0, d * 0.012), 0.25, 22), "rubber", small=False)
        m.add(lathe([(0.012, 0.0), (0.030, 0.06), (0.022, 0.108), (0.012, 0.108)], c, V(0, 0, d), 16), "lamp", uv2=(0.35 if s * d < 0 else 0.65, 0.0), small=False)
        a = np.radians(np.linspace(-20, 200, 10))
        g = np.array([[c + V(0.125 * math.cos(q), 0.125 * math.sin(q), d * r) for q in a] for r in (0.012, 0.26)])
        m.add(K.sheet(g, 0.004), "rubber", lod=1, small=False, cull=False)


def crossbuck(m, y, z, d):
    for a, spot in ((45.0, "railroad"), (-45.0, "crossing")):
        R = K.rot(Z, a)
        r, u = R @ (X * d), R @ Y
        if d < 0:
            r, u = K.rot(Z, -a) @ X * -1, K.rot(Z, -a) @ Y
        zz = z + d * (0.045 if spot == "railroad" else 0.05)
        c = V(0, y, zz)
        m.add(plate(outline([(-0.61, -0.115), (0.61, -0.115), (0.61, 0.115), (-0.61, 0.115)]), 0.004, c - V(0, 0, d * 0.006), V(0, 0, d), u), "alu", small=False)
        decal(m, spot, c, r, u, w=1.22, h=0.23, mat="sign", off=0.002)


def mast_base(m, h, r=0.055, y=0.0):
    m.add(box(V(0, y + 0.02, 0), (0.62, 0.30, 0.62)), "concrete", small=False)
    m.add(box(V(0, y + 0.28, 0), (0.36, 0.24, 0.36), 0.02), "alu", small=False)
    m.add(cyl(V(0, y + 0.3, 0), V(0, h, 0), r, 12), "alu", small=False)
    m.add(lathe([(0, r), (0.03, r * 0.8), (0.05, 0)], V(0, h, 0), Y, 10), "alu")


def flasher(level, gate="none"):
    """Crossbuck with flashing lamps on both sides, bell; gate = "up" / "down" / "snapped" / "none". The road is at -x of the mast, traffic comes from +z."""
    m = Model(level)
    mast_base(m, 4.35)
    for d in (1, -1):
        crossbuck(m, 3.75, 0.055 * d, d)
        flasher_pair(m, 2.72, 0.07 * d, d)
    m.add(box(V(0, 3.17, 0.055), (0.70, 0.36, 0.006)), "alu", small=False)
    decal(m, "tracks3", V(0, 3.17, 0.060), X, Y, w=0.68, h=0.35, mat="sign")
    m.add(lathe([(0, 0.0), (0, 0.17), (0.05, 0.17), (0.13, 0.12), (0.16, 0.0)], V(0, 4.20, 0.10), V(0, 0, 1), 14), "rust", lod=1)
    if gate != "none":
        m.add(box(V(0.0, 1.02, -0.36), (0.42, 0.62, 0.50), 0.04), "alu", small=False)
        m.add(cyl(V(-0.32, 1.02, -0.36), V(0.32, 1.02, -0.36), 0.06, 10), "rust")
        ang = {"up": 86.0, "down": 1.5, "snapped": 12.0}[gate]
        L = {"up": 5.6, "down": 5.6, "snapped": 1.9}[gate]
        R = K.rot(Z, -ang)
        o = V(0, 1.05, -0.62)
        arm = []
        n = int(L / 0.405)
        for i in range(n):
            a, b = 0.35 + i * 0.405, 0.35 + (i + 1) * 0.405
            c = V(-(a + b) / 2, 0, 0)
            taper = 0.115 - 0.05 * i / 14
            M = box(c, (0.405, taper, 0.022))
            m.add((M[0] @ R.T + o, M[1], M[2]), "white_line" if i % 2 else "sign", uv2=(0.255, 0.835) if i % 2 == 0 else None, small=False)
        for g in (-1, 1):  # the arm's root and its counterweight
            M = join([box(V(0.45, 0, g * 0.10), (1.5, 0.12, 0.02)), box(V(1.1, 0, g * 0.10), (0.42, 0.34, 0.09))])
            m.add((M[0] @ R.T + o, M[1], M[2]), "rust", small=False)
        if gate != "snapped" and level > 0:
            for a in (1.8, 3.6, 5.4):
                c = (R @ V(-a, 0.10, 0)) + o
                m.add(cyl(c - V(0, 0, 0.05), c + V(0, 0, 0.05), 0.055, 10), "lamp", uv2=(0.35, 0))
        if gate == "snapped" and level > 0:  # splintered end, the rest lies in the ditch
            m.add(turn(box(V(-2.2, 0.06, 0.8), (3.2, 0.09, 0.022)), Y, 24), "white_line", small=False)
    return m


def crossbuck_post(level):
    m = Model(level)
    m.add(box(V(0, 1.75, 0), (0.10, 3.9, 0.10)), "timber", small=False)
    for d in (1, -1):
        crossbuck(m, 3.25, 0.05 * d, d)
    m.add(box(V(0, 2.55, 0.055), (0.5, 0.26, 0.004)), "alu", small=False)
    decal(m, "private", V(0, 2.55, 0.058), X, Y, w=0.5, h=0.26, mat="sign")
    return m


def signal_head(m, c, d=1, aspects=(1.0, 1.2, 1.4)):
    n = len(aspects)
    c = np.asarray(c, float)
    o = outline([(-0.27, -0.30 * n / 2 - 0.10, 0.2), (0.27, -0.30 * n / 2 - 0.10, 0.2), (0.27, 0.30 * n / 2 + 0.10, 0.2), (-0.27, 0.30 * n / 2 + 0.10, 0.2)], 0, 5)
    m.add(plate(o, 0.012, c, V(0, 0, d), Y), "rubber", small=False)
    m.add(box(c - V(0, 0, d * 0.11), (0.32, 0.30 * n, 0.22), 0.03), "rubber", small=False)
    for i, k in enumerate(aspects):
        q = c + V(0, 0.30 * ((n - 1) / 2 - i), d * 0.012)
        m.add(cyl(q, q + V(0, 0, d * 0.02), 0.105, 16), "lamp", uv2=(k, 0.0), small=False)
        a = np.radians(np.linspace(-25, 205, 9))
        g = np.array([[q + V(0.125 * math.cos(t), 0.125 * math.sin(t), d * r) for t in a] for r in (0.0, 0.28)])
        m.add(K.sheet(g, 0.004), "rubber", lod=1, small=False, cull=False)


def signal_mast(level):
    """Colour-light signal on a mast with ladder and platform, 6 m."""
    m = Model(level)
    mast_base(m, 6.1, 0.07)
    signal_head(m, V(0, 5.35, 0.14))
    m.add(box(V(0, 1.1, -0.26), (0.55, 0.85, 0.32), 0.02), "alu", small=False)
    if level > 0:
        for s in (-1, 1):
            m.add(cyl(V(s * 0.20, 0.3, -0.42), V(s * 0.20, 5.6, -0.42), 0.014, 6), "alu", small=False)
        for i in range(17):
            m.add(cyl(V(-0.20, 0.5 + i * 0.3, -0.42), V(0.20, 0.5 + i * 0.3, -0.42), 0.010, 5), "alu", lod=2)
        m.add(box(V(0, 4.45, -0.35), (0.75, 0.03, 0.60)), "galv", small=False)
        m.add(tube(K.bent([V(-0.36, 4.45, -0.64), V(-0.36, 5.4, -0.64), V(0.36, 5.4, -0.64), V(0.36, 4.45, -0.64)], 0.06, 3), 0.014, 6), "alu", small=False)
    return m


def signal_bridge(level):
    """Cantilever over two tracks: post, truss arm toward -x, two heads each way."""
    m = Model(level)
    m.add(box(V(0, 0.15, 0), (1.3, 0.5, 1.3)), "concrete", small=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add(box(V(sx * 0.32, 3.9, sz * 0.32), (0.09, 7.6, 0.09)), "alu", small=False)
    for i in range(8):
        y = 0.5 + i * 0.92
        for sz in (-1, 1):
            m.add(cyl(V(-0.32, y, sz * 0.32), V(0.32, y + 0.92, sz * 0.32), 0.022, 5), "alu", lod=1, small=False)
            m.add(cyl(V(sz * 0.32, y + 0.92, -0.32), V(sz * 0.32, y, 0.32), 0.022, 5), "alu", lod=1, small=False)
    L = 13.5
    for y in (7.0, 7.7):
        for sz in (-1, 1):
            m.add(box(V(-L / 2 + 0.36, y, sz * 0.32), (L, 0.08, 0.08)), "alu", small=False)
    n = 14
    for i in range(n):
        x0, x1 = 0.36 - L * i / n, 0.36 - L * (i + 1) / n
        for sz in (-1, 1):
            m.add(cyl(V(x0, 7.0 if i % 2 else 7.7, sz * 0.32), V(x1, 7.7 if i % 2 else 7.0, sz * 0.32), 0.02, 5), "alu", lod=1, small=False)
    m.add(box(V(-L / 2 + 0.36, 7.06, 0), (L, 0.03, 0.66)), "galv", small=False)
    if level > 0:
        for sz in (-1, 1):
            m.add(tube([V(0.3, 8.7, sz * 0.36), V(-L + 0.4, 8.7, sz * 0.36)], 0.018, 6), "alu", small=False)
            for i in range(8):
                m.add(cyl(V(0.3 - i * (L - 0.3) / 7, 7.7, sz * 0.36), V(0.3 - i * (L - 0.3) / 7, 8.7, sz * 0.36), 0.016, 5), "alu", small=False)
    for x in (-6.0, -12.2):
        for d in (1, -1):
            signal_head(m, V(x, 6.35, d * 0.45), d)
            m.add(cyl(V(x, 6.75, d * 0.34), V(x, 7.02, d * 0.34), 0.05, 8), "alu", small=False)
    return m


def cabinet(level):
    """Signal house: aluminium hut with a door, on a slab."""
    m = Model(level)
    m.add(box(V(0, 0.0, 0), (2.5, 0.35, 3.2)), "concrete", small=False)
    m.add(box(V(0, 1.35, 0), (1.85, 2.35, 2.6), 0.02), "alu", small=False)
    P = [(-1.05, 2.52), (0, 2.78), (1.05, 2.52)]
    m.add(plate(outline([(-1.05, 2.50), (1.05, 2.50), (1.05, 2.56), (0, 2.80), (-1.05, 2.56)]), 2.85, V(0, 0, -1.42), Z, Y), "galv", small=False)
    for z in (-0.62, 0.62):
        m.add(box(V(0.935, 1.32, z), (0.03, 2.05, 1.12)), "alu", small=False)
        m.add(box(V(0.96, 1.3, z * 0.35), (0.04, 0.16, 0.05)), "rust", lod=1)
    if level == 2:
        for i in range(6):
            m.add(box(V(0.955, 0.55 + i * 0.05, -0.62), (0.012, 0.03, 0.6)), "rubber")
        m.add(box(V(-0.96, 1.0, 0.4), (0.14, 0.6, 0.4), 0.02), "alu")
        m.add(cyl(V(-0.98, 0.1, 0.4), V(-0.98, 0.75, 0.4), 0.03, 7), "alu")
    m.add(box(V(0.955, 1.72, 0.62), (0.006, 0.26, 0.5)), "alu", lod=1)
    decal(m, "notres", V(0.96, 1.72, 0.62), V(0, 0, -1), Y, w=0.5, h=0.26, mat="sign")
    return m


def relay_box(level):
    m = Model(level)
    m.add(box(V(0, 0.05, 0), (0.75, 0.35, 0.55)), "concrete", small=False)
    m.add(box(V(0, 0.85, 0), (0.62, 1.25, 0.42), 0.02), "alu", small=False)
    m.add(box(V(0, 1.50, 0), (0.70, 0.05, 0.50)), "alu", small=False)
    m.add(box(V(0.12, 0.85, 0.22), (0.05, 0.14, 0.03)), "rust", lod=1)
    return m


def milepost(level, n=190):
    m = Model(level)
    m.add(box(V(0, 1.1, 0), (0.09, 2.6, 0.05)), "alu", small=False)
    for d in (1, -1):
        m.add(box(V(0, 2.15, d * 0.028), (0.34, 0.34, 0.004)), "alu", small=False)
        decal(m, "mile%d" % n, V(0, 2.15, d * 0.031), X * d, Y, w=0.34, h=0.34, mat="sign")
    return m


def whistle_post(level):
    m = Model(level)
    m.add(box(V(0, 1.0, 0), (0.09, 2.3, 0.09)), "timber", small=False)
    for d in (1, -1):
        m.add(box(V(0, 1.95, d * 0.05), (0.42, 0.42, 0.004)), "alu", small=False)
        decal(m, "whistle", V(0, 1.95, d * 0.053), X * d, Y, w=0.42, h=0.42, mat="sign")
    return m


def sign_post(level, spot):
    m = Model(level)
    m.add(box(V(0, 0.9, 0), (0.05, 2.1, 0.03)), "rust", small=False)
    m.add(box(V(0, 1.62, 0.02), (0.72, 0.38, 0.004)), "alu", small=False)
    decal(m, spot, V(0, 1.62, 0.023), X, Y, w=0.72, h=0.38, mat="sign")
    return m


def station_sign(level):
    m = Model(level)
    for s in (-1, 1):
        m.add(box(V(s * 1.35, 1.4, 0), (0.12, 3.2, 0.12)), "timber", small=False)
    m.add(box(V(0, 2.45, 0), (2.9, 0.78, 0.06)), "timber", small=False)
    for d in (1, -1):
        decal(m, "kearney", V(0, 2.45, d * 0.032), X * d, Y, w=2.8, h=0.70, mat="sign")
    return m


def line_pole(level):
    """Old telegraph pole of the railway: two cross arms with glass insulators, no wires left."""
    m = Model(level)
    m.add(lathe([(-0.6, 0), (-0.6, 0.15), (7.4, 0.10), (7.45, 0.0)], V(0, 0, 0), Y, 9), "timber", small=False)
    for y in (6.95, 6.35):
        m.add(box(V(0, y, 0.12), (2.5, 0.11, 0.09)), "timber", small=False)
        if level > 0:
            for s in (-1, 1):
                m.add(cyl(V(s * 0.72, y - 0.05, 0.12), V(0, y - 0.62, 0.10), 0.015, 5), "rust", small=False)
            for i, x in enumerate((-1.15, -0.85, -0.55, 0.55, 0.85, 1.15)):
                if (i * 5 + int(y * 10)) % 7 == 0:
                    continue
                m.add(cyl(V(x, y + 0.05, 0.12), V(x, y + 0.14, 0.12), 0.012, 5), "rust", lod=2)
                m.add(lathe([(0.10, 0.0), (0.10, 0.045), (0.16, 0.040), (0.20, 0.018), (0.215, 0.0)], V(x, y, 0.12), Y, 8), "dark_glass", lod=1, small=level < 2)
    return m


def switch_stand(level):
    """Hand-thrown switch: stand on two long ties beside the points, target, lever."""
    m = Model(level)
    y = -0.17
    for z in (-0.28, 0.28):
        P, F, T = box(V(2.0, y - 0.09, z), (1.6, 0.18, 0.23), 0.01)
        m.add((P, F, np.column_stack([P[:, 0], P[:, 2]])), "timber", small=False)
    m.add(box(V(2.25, y + 0.12, 0), (0.42, 0.24, 0.40), 0.03), "rust", small=False)
    m.add(cyl(V(2.25, y + 0.2, 0), V(2.25, y + 1.75, 0), 0.022, 8), "rust", small=False)
    m.add(tube(K.curve([V(2.25, y + 0.18, 0.12), V(2.35, y + 0.20, 0.45), V(2.40, y + 0.10, 0.85)], 8), 0.018, 6), "rust", small=False)
    m.add(cyl(V(0.72, y + 0.05, 0), V(2.1, y + 0.08, 0), 0.018, 6), "rust", small=False)
    o = outline([(-0.30, 0.0, 0.05), (0.0, -0.11, 0.05), (0.30, 0.0, 0.05), (0.0, 0.11, 0.05)])
    m.add(plate(o, 0.006, V(2.25, y + 1.55, 0.022), Z, Y), "lamp", uv2=(0.35, 0), small=False)
    m.add(plate(K.circle((0, 0), 0.15, 14), 0.006, V(2.272, y + 1.18, 0.0), X, Y), "lamp", uv2=(1.0, 0), small=False)
    return m


def switch_motor(level):
    m = Model(level)
    y = -0.17
    for z in (-0.28, 0.28):
        P, F, T = box(V(2.0, y - 0.09, z), (1.7, 0.18, 0.23), 0.01)
        m.add((P, F, np.column_stack([P[:, 0], P[:, 2]])), "timber", small=False)
    m.add(box(V(2.0, y + 0.14, 0), (0.95, 0.27, 0.42), 0.04), "alu", small=False)
    m.add(box(V(1.72, y + 0.30, 0), (0.30, 0.10, 0.36), 0.03), "alu")
    for z in (-0.1, 0.12):
        m.add(cyl(V(0.6, y + 0.05, z), V(1.6, y + 0.09, z), 0.020, 6), "rust", small=False)
    m.add(tube(K.curve([V(2.3, y + 0.1, 0.18), V(2.6, y - 0.02, 0.5), V(2.9, y - 0.16, 0.9)], 7), 0.026, 6), "rubber")
    return m


def bumper(level):
    """End of a spur: bent rails holding a timber across."""
    m = Model(level)
    for s in (-1, 1):
        m.add(tube(K.curve([V(s * 0.75, -0.08, -1.7), V(s * 0.75, 0.45, -0.8), V(s * 0.75, 0.95, 0.0)], 8), 0.055, 6), "rust", small=False)
        m.add(tube(K.curve([V(s * 0.75, -0.08, 1.5), V(s * 0.75, 0.5, 0.6), V(s * 0.75, 0.95, 0.05)], 8), 0.055, 6), "rust", small=False)
    P, F, T = box(V(0, 0.92, -0.10), (2.3, 0.34, 0.30), 0.02)
    m.add((P, F, np.column_stack([P[:, 0], P[:, 1]])), "timber", small=False)
    m.add(box(V(0, 0.92, -0.26), (0.55, 0.36, 0.03)), "rust", small=False)
    return m


def tie_pile(level):
    """Old ties thrown on a heap beside the track."""
    m = Model(level)
    r = np.random.default_rng(5)
    for i in range(13):
        lay = 0 if i < 6 else (1 if i < 10 else 2)
        P, F, T = box(V(0, 0, 0), (2.59, 0.18, 0.23), 0.012 if level == 2 else 0.0)
        a = r.uniform(-9, 9) + (0 if lay != 1 else 4)
        R = K.rot(Y, a) @ K.rot(Z, r.uniform(-3, 3))
        c = V(r.uniform(-0.2, 0.2), 0.10 + 0.19 * lay, ((i if lay == 0 else (i - 6 if lay == 1 else i - 10)) - (2.5 if lay == 0 else (1.5 if lay == 1 else 1))) * 0.30 + r.uniform(-0.03, 0.03))
        m.add((P @ R.T + c, F, np.column_stack([P[:, 0] + i, P[:, 2] * 0.5 + P[:, 1]])), "timber", small=False)
    P, F, T = box(V(0, 0, 0), (2.59, 0.18, 0.23), 0.012)
    R = K.rot(Y, 38) @ K.rot(Z, 14)
    m.add((P @ R.T + V(0.9, 0.34, 1.35), F, np.column_stack([P[:, 0], P[:, 2] * 0.5 + P[:, 1]])), "timber", small=False)
    return m


def girder_deck(level, L=27.0):
    """One track of the canal bridge: two riveted plate girders, floor beams between them, concrete abutments at both ends."""
    m = Model(level)
    h = L / 2
    for s in (-1, 1):
        x = s * 2.42
        m.add(box(V(x, 0.02, 0), (0.022, 1.86, L)), "under", small=False, cull=False, rust=0.5)
        for y in (-0.92, 0.96):
            m.add(box(V(x, y, 0), (0.46, 0.05, L)), "under", small=False, rust=0.6)
            for g in (-1, 1):
                m.add(box(V(x + g * 0.05, y + (0.10 if y < 0 else -0.10), 0), (0.10, 0.16, L)), "under", small=False, rust=0.4)
        n = 18
        for i in range(n + 1):
            z = -h + 0.12 + i * (L - 0.24) / n
            for g in (-1, 1):
                m.add(box(V(x + g * 0.10, 0.02, z), (0.18, 1.76, 0.022)), "under", small=False, rust=0.4)
                if level == 2:
                    m.many([cyl(V(x + g * 0.012, -0.72 + 0.185 * k, z + 0.055), V(x + g * 0.026, -0.72 + 0.185 * k, z + 0.055), 0.017, 5) for k in range(9)], "rust")
        for d in (-1, 1):  # rounded ends of the girders
            m.add(box(V(x, 0.02, d * (h - 0.02)), (0.46, 1.92, 0.05)), "under", small=False, rust=0.5)
        if level > 0:  # hand rail on brackets
            for y in (1.45, 1.95):
                m.add(tube([V(x, y, -h), V(x, y, h)], 0.018, 6), "rust", small=False)
            for i in range(10):
                m.add(cyl(V(x, 0.96, -h + 0.05 + i * (L - 0.1) / 9), V(x, 1.96, -h + 0.05 + i * (L - 0.1) / 9), 0.022, 6), "rust", small=False)
    for i in range(10):
        z = -h + 1.0 + i * (L - 2.0) / 9
        for y, w in ((-0.86, 0.26), (-0.46, 0.26)):
            m.add(box(V(0, y, z), (4.8, 0.03, w)), "under", small=False, rust=0.5)
        m.add(box(V(0, -0.66, z), (4.8, 0.40, 0.02)), "under", small=False, rust=0.5)
    for s in (-1, 1):
        m.add(box(V(s * 0.80, -0.55, 0), (0.24, 0.32, L - 0.4)), "under", small=False, rust=0.4)
        m.add(box(V(s * 1.86, -0.20, 0), (0.78, 0.045, L)), "galv", small=False)   # walkway plates
    for d in (-1, 1):
        m.add(box(V(0, -3.05, d * (h + 0.35)), (6.4, 4.2, 1.5)), "concrete", small=False, cull=False)
        m.add(box(V(0, -0.55, d * (h + 0.85)), (6.4, 0.9, 0.5)), "concrete", small=False, cull=False)
        for s in (-1, 1):
            m.add(box(V(s * 2.42, -0.94, d * (h - 0.4)), (0.6, 0.06, 0.5)), "rust")
    return m


def wing_wall(level):
    """Concrete wall that holds the bank beside the bridge; runs from z = 0 to +7, sloping down."""
    m = Model(level)
    o = outline([(0, -4.6), (7.2, -4.6), (7.2, -2.9), (0.5, -0.35), (0, -0.35)])
    m.add(side_frame(o, [], 0.0, 0.5, 0.0), "concrete", small=False, cull=False)
    return m


GEAR = {
    "girder_deck": (girder_deck, {"boxes": [[s * 2.42, 0.02, 0, 0.4, 1.9, 27.0] for s in (-1, 1)] + [[0, -0.45, 0, 4.8, 0.5, 27.0]] + [[0, -2.6, d * 13.85, 6.4, 4.4, 1.5] for d in (-1, 1)]}), "wing_wall": (wing_wall, {"boxes": [[0, -2.8, 2.2, 0.5, 3.6, 4.4]]}),
    "tie_concrete": (tie_concrete, {}), "tie_wood": (tie_wood, {}), "tie_old": (lambda l: tie_wood(l, False), {}), "joint": (joint, {}),
    "panel_concrete": (lambda l: panel(l, "concrete"), {}), "panel_rubber": (lambda l: panel(l, "rubber"), {}), "panel_timber": (lambda l: panel(l, "timber"), {}),
    "flasher": (lambda l: flasher(l), {"solid": [0.5, 4.3]}), "gate_up": (lambda l: flasher(l, "up"), {"solid": [0.5, 4.3]}), "gate_down": (lambda l: flasher(l, "down"), {"solid": [0.5, 4.3]}), "gate_snapped": (lambda l: flasher(l, "snapped"), {"solid": [0.5, 4.3]}),
    "crossbuck": (crossbuck_post, {"solid": [0.15, 3.6]}), "signal_mast": (signal_mast, {"solid": [0.5, 6.0]}), "signal_bridge": (signal_bridge, {"solid": [0.9, 7.6]}), "cabinet": (cabinet, {"solid": [1.95, 2.6, 2.7]}), "relay_box": (relay_box, {"solid": [0.65, 1.5]}),
    "mile187": (lambda l: milepost(l, 187), {}), "mile188": (lambda l: milepost(l, 188), {}), "mile189": (lambda l: milepost(l, 189), {}), "mile190": (lambda l: milepost(l, 190), {}), "mile191": (lambda l: milepost(l, 191), {}), "mile192": (lambda l: milepost(l, 192), {}),
    "whistle_post": (whistle_post, {}), "yard_limit": (lambda l: sign_post(l, "yard"), {}), "no_trespass": (lambda l: sign_post(l, "notres"), {}), "men_at_work": (lambda l: sign_post(l, "menwork"), {}), "station_sign": (station_sign, {"solid": [0.2, 3.0]}),
    "line_pole": (line_pole, {"solid": [0.3, 7.4]}), "switch_stand": (switch_stand, {}), "switch_motor": (switch_motor, {}), "bumper": (bumper, {"solid": [2.2, 1.1]}), "tie_pile": (tie_pile, {"solid": [2.4, 0.6, 1.9]}),
}
