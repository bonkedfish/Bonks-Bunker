# stock.py (D-227) - freight cars, a road engine and a caboose, own designs at real sizes. Each function build(level) -> Model; CARS lists them with their collision boxes.
# Colour zones on "paint": 0 = the car's colour A, 1 = colour B. Boxes: [centre x, y, z, size x, y, z] in the car's frame (y from the rail top); "cyl": lying cylinder.
# Depends on: rail_model.py.
from rail_model import *

W = 1.46          # half width of a car's body
FLOOR = 1.12      # boxcar floor over the rail


def side_panel(m, s, z0, z1, y0, y1, x, pitch=1.12, top=0.05, foot=0.13, depth=0.06, zone=0.0, mat="paint", n=3, lod=0, inward=0.0):
    """Side of a car with upright posts pressed into it. s = side, from z0 to z1."""
    out = V(s, 0, 0)
    P = ribs(abs(z1 - z0), pitch, top, foot, depth, m.level == 2) if m.level > 0 else [(0, 0), (abs(z1 - z0), 0)]
    m.add(profile_sheet(P, (V(s * x, y0, min(z0, z1)), V(0, 0, 1), out), V(0, y1 - y0, 0), n if m.level == 2 else 1), mat, uv2=(0.13 + s * 0.05, zone), small=False, lod=lod, cull=False)


def roof(m, half, x, y0, y1, pitch=1.22, zone=0.0, mat="galv", over=0.05):
    """Low gabled roof of pressed panels, with seam caps."""
    n = max(2, int(round(2 * half / pitch)))
    L = m.level
    for s in (-1, 1):
        a, b = V(s * (x + over), y0, -half), V(0, y1, -half)
        up = K.unit(np.cross(b - a, Z)) * (1 if np.cross(b - a, Z)[1] > 0 else -1)
        P = ribs(2 * half, pitch / 2 if L == 2 else pitch, 0.10, 0.28, 0.022) if L == 2 else [(0, 0), (2 * half, 0)]
        m.add(profile_sheet(P, (a, Z, up), b - a, 2 if L == 2 else 1), mat, uv2=(0.4, zone), small=False, cull=False)
        if L > 0:
            for i in range(n + 1):
                z = -half + 2 * half * i / n
                m.add(quadbox(V(s * (x + over), y0 + 0.012, z), V(0, y1 + 0.012, z), 0.055, 0.028), mat, uv2=(0.5 + 0.03 * i, zone), small=False)
        m.add(box(V(s * (x + over - 0.02), y0 - 0.035, 0), (0.05, 0.09, 2 * half + 0.06)), "paint", uv2=(0.3, 0.0), small=False)


def quadbox(a, b, w, h):
    """Bar from a to b, w wide along z, h high."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = K.unit(b - a)
    u = K.unit(np.cross(Z, d))
    if u[1] < 0:
        u = -u
    c = []
    for p in (a, b):
        for i, j in ((-1, 0), (1, 0), (1, 1), (-1, 1)):
            c.append(p + Z * i * w / 2 + u * j * h)
    F = [[0, 1, 5], [0, 5, 4], [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7], [0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7]]
    return K.fix((np.array(c), np.array(F), np.zeros((8, 2))))


def car_end(m, d, half, x, y0, y1, peak, zone=0.0, rows=9):
    """Pressed steel end: rows of long flat ribs across."""
    z = d * half
    P = ribs(y1 - y0, (y1 - y0) / rows, 0.07, 0.24, 0.07) if m.level > 0 else [(0, 0), (y1 - y0, 0)]
    m.add(profile_sheet(P, (V(-x, y0, z), Y, V(0, 0, d)), V(2 * x, 0, 0), 4 if m.level == 2 else 1), "paint", uv2=(0.61, zone), small=False, cull=False)
    a, b, c = V(-x, y1, z), V(x, y1, z), V(0, peak, z)
    F = np.array([[0, 1, 2]] if d > 0 else [[0, 2, 1]])
    m.add((np.array([a, b, c]), F, np.zeros((3, 2))), "paint", uv2=(0.61, zone), small=False, cull=False)
    for s in (-1, 1):
        m.paint(box(V(s * (x - 0.03), (y0 + y1) / 2, z), (0.10, y1 - y0 + 0.06, 0.10)), zone, small=False)


def boxcar(level, doors="open"):
    """Fifty-foot boxcar; doors = "open" (both slid aside), "half" (right one open), "shut"."""
    m = Model(level)
    H, Y0, Y1, PK = 7.72, 1.02, 4.02, 4.24
    D = 1.62  # half the door opening
    for s in (-1, 1):
        for g in (-1, 1):
            side_panel(m, s, g * D, g * H, Y0, Y1, W)
        m.paint(box(V(s * W, Y0 + 0.02, 0), (0.12, 0.22, 2 * H)), small=False)             # side sill
        m.paint(box(V(s * (W + 0.02), Y1 - 0.02, 0), (0.12, 0.13, 2 * H)), small=False)
        m.paint(box(V(s * W, Y0 - 0.13, 0), (0.07, 0.20, 2 * D + 2.2)), small=False)
        for g in (-1, 1):
            m.paint(box(V(s * (W + 0.02), (Y0 + Y1) / 2, g * (D + 0.05)), (0.14, Y1 - Y0, 0.10)), small=False)
        slid = doors == "open" or (doors == "half" and s > 0)
        zc = s * (2 * D + 0.18) if slid else 0.0
        xd = W + 0.115
        P = ribs(2 * D + 0.14, 0.44, 0.10, 0.20, 0.03) if level > 0 else [(0, 0), (2 * D + 0.14, 0)]
        for face, off in ((s, 0.0), (-s, -0.04)) if level > 0 else ((s, 0.0),):  # corrugated the long way
            q = ribs(Y1 - Y0 - 0.1, 0.36, 0.10, 0.22, 0.032) if level > 0 else [(0, 0), (Y1 - Y0 - 0.1, 0)]
            m.add(profile_sheet(q, (V(s * (xd + off), Y0 + 0.05, zc - D - 0.07), Y, V(face, 0, 0)), V(0, 0, 2 * D + 0.14), 3 if level == 2 else 1), "paint", uv2=(0.77, 1.0), small=False, cull=False)
        for z in (-D - 0.04, D + 0.04, 0.0):
            m.paint(box(V(s * (xd + 0.02), (Y0 + Y1) / 2, zc + z), (0.07, Y1 - Y0 - 0.1, 0.07)), 1.0, small=False)
        for y in (Y0 + 0.07, Y1 - 0.07):
            m.paint(box(V(s * (xd + 0.02), y, zc), (0.07, 0.08, 2 * D + 0.14)), 1.0, small=False)
        m.add(box(V(s * (W + 0.13), Y0 - 0.03, s * D * 1.05), (0.09, 0.05, 4 * D + 0.6)), "rust", small=False)   # tracks the door runs on
        m.add(box(V(s * (W + 0.13), Y1 + 0.05, s * D * 1.05), (0.10, 0.07, 4 * D + 0.6)), "rust", small=False)
        if level > 0:
            m.add(cyl(V(s * (xd + 0.07), Y0 + 0.2, zc - s * 0.75), V(s * (xd + 0.07), Y1 - 0.2, zc - s * 0.75), 0.018, 7), "rust", small=False)
            m.add(box(V(s * (xd + 0.075), 2.0, zc - s * 0.75), (0.03, 0.10, 0.42)), "rust")
            for zz in (zc - 0.9, zc + 0.9):
                m.add(box(V(s * (xd + 0.05), Y0 - 0.02, zz), (0.05, 0.16, 0.22), 0.01), "rust")
        # lettering
        far = -s
        decal(m, "mark", V(s * (W + 0.062), 2.92, far * 5.2), V(0, 0, -s), Y, w=1.9, vary=2)
        decal(m, "data", V(s * (W + 0.062), 1.62, far * 5.2), V(0, 0, -s), Y, w=1.9, vary=2)
        decal(m, "graffiti", V(s * (W + 0.0635), 2.05, s * 5.0) if not slid else V(s * (xd + 0.036), 2.1, zc), V(0, 0, -s), Y, w=5.0 if not slid else 3.3, vary=3, side=1 + s, mat="graffiti", base=0 if not slid else 4)
        decal(m, "chalk", V(s * (W + 0.064), 1.45, far * 2.6), V(0, 0, -s), Y, w=0.7, vary=4, side=1 + s, mat="graffiti", lod=1)
        ladder(m, V(s * (W + 0.045), 0, s * (H - 0.34)), V(s, 0, 0), 1.0, 3.95)
        ladder(m, V(s * (W + 0.045), 0, -s * (H - 0.34)), V(s, 0, 0), 1.0, 2.2)
    for d in (-1, 1):
        car_end(m, d, H, W, Y0, Y1, PK)
        ladder(m, V(-d * (W - 0.32), 0, d * (H + 0.06)), V(0, 0, d), 1.0, 3.95)
        decal(m, "mark", V(d * 0.35, 3.60, d * (H + 0.075)), V(d, 0, 0), Y, w=1.3, vary=2, side=3)
        coupler(m, d * (H + 0.02), d)
        freight_truck(m, d * 5.9)
        m.add(box(V(d * 0.95, 1.0, d * (H + 0.17)), (0.9, 0.03, 0.30)), "galv")
    brake_wheel(m, V(0.62, 3.05, H + 0.06), 1)
    roof(m, H, W, Y1 + 0.03, PK)
    underframe(m, H, FLOOR)
    end_sill(m, H, FLOOR)
    if doors == "shut":
        m.add(quad(V(-W, FLOOR - 0.02, -H), V(W, FLOOR - 0.02, -H), V(W, FLOOR - 0.02, H), V(-W, FLOOR - 0.02, H)), "under", small=False)
        return m
    # inside: plank floor, lined walls, steel ceiling
    x, yi = W - 0.06, Y1 - 0.02
    m.add(quad(V(-x - 0.05, FLOOR, H), V(x + 0.05, FLOOR, H), V(x + 0.05, FLOOR, -H), V(-x - 0.05, FLOOR, -H), 6 if level == 2 else 2, 18 if level == 2 else 4), "plank", uv2=(0.2, 0.0), small=False, cull=False)
    m.add(quad(V(-W, FLOOR - 0.05, -H), V(W, FLOOR - 0.05, -H), V(W, FLOOR - 0.05, H), V(-W, FLOOR - 0.05, H)), "under", small=False)
    nv = 5 if level == 2 else 1
    for s in (-1, 1):
        for a, b in (((-H + 0.06, -D), (D, H - 0.06)) if doors != "half" or s > 0 else ((-H + 0.06, H - 0.06),)):
            nz = (6 if level == 2 else 2) * (1 if b - a < 8 else 2)
            p = [V(s * x, FLOOR, a), V(s * x, FLOOR, b), V(s * x, yi, b), V(s * x, yi, a)]
            q = quad(*(p if s > 0 else [p[1], p[0], p[3], p[2]]), nz, nv)
            m.add(q, "plank", uv2=(0.35 if s < 0 else 0.55, 1.0), small=False, cull=False)
        if level == 2:
            for g in (-1, 1):
                m.add(box(V(s * (W - 0.03), (FLOOR + yi) / 2, g * D), (0.14, yi - FLOOR, 0.05)), "rust", small=False)
    for d in (-1, 1):
        z = d * (H - 0.06)
        p = [V(-x, FLOOR, z), V(x, FLOOR, z), V(x, yi, z), V(-x, yi, z)]
        m.add(quad(*(p if d < 0 else [p[1], p[0], p[3], p[2]]), 4 if level == 2 else 1, nv), "plank", uv2=(0.75, 1.0), small=False, cull=False)
    for s in (-1, 1):
        p = [V(0, PK - 0.03, H), V(s * W, Y1, H), V(s * W, Y1, -H), V(0, PK - 0.03, -H)]
        q = quad(*p, 1, 10 if level == 2 else 2)
        if (np.cross(q[0][q[1][0][1]] - q[0][q[1][0][0]], q[0][q[1][0][2]] - q[0][q[1][0][0]]))[1] > 0:
            q = (q[0], q[1][:, ::-1], q[2])
        m.add(q, "galv", uv2=(0.9, 0.0), small=False, cull=False)
        if level == 2:
            for i in range(13):
                m.add(box(V(s * 0.72, (Y1 + PK) / 2 - 0.05, -H + 0.6 + i * 1.2), (1.4, 0.05, 0.05), 0.0, K.rot(Z, -s * math.degrees(math.atan2(PK - Y1, W)))), "rust")
    return m


def boxcar_boxes(doors):
    H, D, T = 7.72, 1.62, 4.10
    b = [[0, FLOOR - 0.14, 0, 2.92, 0.28, 2 * H], [0, T + 0.02, 0, 2.7, 0.16, 2 * H]]
    for s in (-1, 1):
        if doors == "shut" or (doors == "half" and s < 0):
            b.append([s * W, 2.55, 0, 0.14, 2.95, 2 * H])
        else:
            for g in (-1, 1):
                b.append([s * W, 2.55, g * (H + D) / 2, 0.14, 2.95, H - D])
            b.append([s * (W + 0.12), 2.52, s * 2 * D + s * 0.18, 0.12, 3.0, 2 * D + 0.1])
    for d in (-1, 1):
        b.append([0, 2.55, d * H, 2.92, 2.95, 0.16])
        b.append([0, 0.62, d * 5.9, 2.3, 0.8, 2.6])
    return b


def hopper(level):
    """Covered grain hopper: three bays, round sides, trough hatches and a running board on the roof."""
    m = Model(level)
    H, Y0, Y1 = 7.55, 1.62, 4.10
    L = level
    n = 11 if L == 2 else (7 if L == 1 else 4)
    t = np.linspace(0, 1, n)
    for s in (-1, 1):  # the bowed side sheet with posts
        xs = 1.36 + 0.13 * np.sin(np.pi * t) ** 0.8
        ys = Y0 + (Y1 - Y0) * t
        P = ribs(2 * H - 1.9, 1.10, 0.05, 0.12, 0.05, True) if L == 2 else [(0, 0), (2 * H - 1.9, 0)]
        rows = []
        for i in range(n):
            nx = V(s, 0, 0)
            rows.append([V(s * (xs[i] + h), ys[i], -H + 0.95 + z) for z, h in P])
        G = np.array(rows)
        k, c = G.shape[:2]
        F = []
        for j in range(k - 1):
            for i in range(c - 1):
                a = j * c + i
                F += [[a, a + 1, a + c + 1], [a, a + c + 1, a + c]]
        F = np.array(F)
        Q = G.reshape(-1, 3)
        if np.cross(Q[F[0][1]] - Q[F[0][0]], Q[F[0][2]] - Q[F[0][0]])[0] * s < 0:
            F = F[:, ::-1]
        m.add((Q, F, np.column_stack([Q[:, 2], Q[:, 1]])), "paint", uv2=(0.2, 0.0), small=False, cull=False, angle=30)
        m.paint(box(V(s * 1.38, Y0 - 0.04, 0), (0.14, 0.24, 2 * H)), small=False)
        m.paint(box(V(s * 1.34, Y1 + 0.02, 0), (0.12, 0.12, 2 * H - 0.3)), small=False)
        decal(m, "name", V(s * 1.545, 3.12, 0.4 * s), V(0, 0, -s), Y, w=7.4, vary=2, side=0)
        decal(m, "mark", V(s * 1.525, 2.42, -s * 4.9), V(0, 0, -s), Y, w=1.7, vary=2, side=0)
        decal(m, "data", V(s * 1.505, 1.98, -s * 4.9), V(0, 0, -s), Y, w=1.7, vary=2, side=0)
        decal(m, "graffiti", V(s * 1.53, 2.20, s * 1.4), V(0, 0, -s), Y, w=3.9, vary=3, side=1 + s, mat="graffiti")
        ladder(m, V(s * 1.40, 0, s * (H - 0.30)), V(s, 0, 0), 0.95, 4.05)
        ladder(m, V(s * 1.40, 0, -s * (H - 0.30)), V(s, 0, 0), 0.95, 2.1)
    # slanted ends and bays
    for d in (-1, 1):
        p = [V(-1.36, 1.55, d * 4.6), V(1.36, 1.55, d * 4.6), V(1.40, 3.55, d * (H - 0.62)), V(-1.40, 3.55, d * (H - 0.62))]
        q = quad(*(p if d < 0 else [p[1], p[0], p[3], p[2]]), 4 if L == 2 else 1, 3 if L == 2 else 1)
        m.add((q[0], q[1][:, ::-1], q[2]), "paint", uv2=(0.3, 0.0), small=False, cull=False)
        m.paint(box(V(0, 3.85, d * (H - 0.62)), (2.78, 0.62, 0.05)), small=False)
        for s in (-1, 1):  # sheer panels beside the slope
            o = [(d * 4.6, 1.55), (d * (H - 0.60), 3.55), (d * (H - 0.60), 4.1), (d * 6.4, 4.1), (d * 6.4, 1.6)]
            m.paint(box(V(s * 1.36, 2.8, d * (H - 0.10)), (0.10, 2.6, 0.12)), small=False)
            if L > 0:
                m.paint(quadbox(V(s * 1.34, 1.6, d * (H - 0.12)), V(s * 0.9, 3.5, d * (H - 0.7)), 0.09, 0.09), small=False)
        m.paint(box(V(0, 1.50, d * (H - 0.55)), (2.70, 0.06, 1.1)), small=False)
        coupler(m, d * (H + 0.02), d)
        freight_truck(m, d * 6.0)
    for i in (-1, 0, 1):
        z = i * 3.05
        for g in (-1, 1):
            # chutes: from wide at the sill to the gate in the middle
            p = [V(-1.38, 1.66, z + g * 1.5), V(1.38, 1.66, z + g * 1.5), V(0.62, 0.52, z + g * 0.36), V(-0.62, 0.52, z + g * 0.36)]
            q = quad(*p, 2, 3 if L == 2 else 1)
            a = np.cross(q[0][q[1][0][1]] - q[0][q[1][0][0]], q[0][q[1][0][2]] - q[0][q[1][0][0]])
            m.add((q[0], q[1] if a[2] * g > 0 else q[1][:, ::-1], q[2]), "paint", uv2=(0.4 + 0.1 * i, 0.0), small=False, cull=False)
        for s in (-1, 1):
            p = [V(s * 1.38, 1.66, z - 1.5), V(s * 1.38, 1.66, z + 1.5), V(s * 0.62, 0.52, z + 0.36), V(s * 0.62, 0.52, z - 0.36)]
            q = quad(*p, 1, 3 if L == 2 else 1)
            a = np.cross(q[0][q[1][0][1]] - q[0][q[1][0][0]], q[0][q[1][0][2]] - q[0][q[1][0][0]])
            m.add((q[0], q[1] if a[0] * s > 0 else q[1][:, ::-1], q[2]), "paint", uv2=(0.45 + 0.1 * i, 0.0), small=False, cull=False)
        m.add(box(V(0, 0.44, z), (1.46, 0.16, 0.80), 0.0), "rust", small=False)
        if L == 2:
            m.add(cyl(V(-1.0, 0.44, z + 0.2), V(1.0, 0.44, z + 0.2), 0.03, 8), "rust")
            for s in (-1, 1):
                m.add(cyl(V(s * 0.98, 0.44, z + 0.2), V(s * 1.03, 0.44, z + 0.2), 0.07, 8), "rust")
    m.add(box(V(0, 1.42, 0), (0.30, 0.32, 2 * H - 0.6)), "under", small=False)
    # roof: flat trough hatches, walkway
    for s in (-1, 1):
        a, b = V(s * 1.36, Y1 + 0.05, -H + 0.6), V(s * 0.40, Y1 + 0.26, -H + 0.6)
        up = np.cross(b - a, Z)
        up = K.unit(up if up[1] > 0 else -up)
        P = ribs(2 * H - 1.2, 1.1, 0.05, 0.12, 0.03) if L == 2 else [(0, 0), (2 * H - 1.2, 0)]
        m.add(profile_sheet(P, (a, Z, up), b - a, 1), "paint", uv2=(0.6, 0.0), small=False, cull=False)
        m.add(box(V(s * 1.10, Y1 + 0.34, 0), (0.46, 0.03, 2 * H - 0.9)), "galv", small=False)
        if L > 0:
            for i in range(9):
                m.add(box(V(s * 1.10, Y1 + 0.24, -H + 0.8 + i * (2 * H - 1.6) / 8), (0.40, 0.18, 0.05)), "paint", uv2=(0.1, 0.0))
    m.paint(quad(V(-0.42, Y1 + 0.26, H - 0.6), V(0.42, Y1 + 0.26, H - 0.6), V(0.42, Y1 + 0.26, -H + 0.6), V(-0.42, Y1 + 0.26, -H + 0.6)), small=False)
    for i in range(4):
        z = (i - 1.5) * 3.3
        m.add(box(V(0, Y1 + 0.33, z), (0.72, 0.10, 3.1), 0.05, None, 0.03), "galv", uv2=(0.2 + 0.17 * i, 0.0), small=False)
        if L == 2:
            for k in range(5):
                m.add(box(V(0, Y1 + 0.395, z - 1.3 + k * 0.65), (0.84, 0.03, 0.06)), "rust")
    m.add(quad(V(-1.0, Y1 + 0.0, -H + 0.62), V(1.0, Y1 + 0.0, -H + 0.62), V(1.36, Y1 + 0.05, -H + 0.60), V(-1.36, Y1 + 0.05, -H + 0.60)), "paint", uv2=(0.2, 0.0), lod=2)
    brake_wheel(m, V(-0.55, 2.55, H - 0.10), 1)
    m.paint(box(V(-0.55, 2.5, H - 0.12), (0.08, 1.9, 0.08)), small=False)
    end_sill(m, H, 1.12)
    m.add(box(V(0, 1.0, 0), (0.30, 0.30, 2 * H - 0.2)), "under", small=False) if L < 2 else None
    for d in (-1, 1):
        m.add(box(V(0, 0.98, d * (H - 1.5)), (0.42, 0.36, 2.9)), "under", small=False, rust=0.3)
    return m


def tank(level):
    """Tank car 16.6 m over the ends, domeless, with dome platform, ladders and saddles."""
    m = Model(level)
    H, R, C = 7.55, 1.44, 2.62
    n = 48 if level == 2 else (22 if level == 1 else 12)
    prof = [(-H, 0.0)]
    for a in np.radians(np.linspace(12, 90, 7 if level == 2 else 4)):
        prof.append((-H + 0.62 - 0.62 * math.cos(a), R * math.sin(a)))
    zs = [-H + 0.64 + i * (2 * H - 1.28) / 6 for i in range(7)]
    for z in zs[1:-1]:  # welds between the rings
        if level == 2:
            prof += [(z - 0.022, R), (z - 0.012, R + 0.007), (z + 0.012, R + 0.007), (z + 0.022, R)]
        else:
            prof += [(z, R)]
    prof += [(-a, b) for a, b in prof[7:0:-1]] if level == 2 else [(-a, b) for a, b in prof[4:0:-1]]
    prof.append((H, 0.0))
    old, K.Q = K.Q, 1.0
    m.add(lathe(prof, V(0, C, 0), Z, n, Y), "paint", uv2=(0.2, 0.0), small=False, angle=24, cull=False)
    K.Q = old
    for s in (-1, 1):
        decal(m, "mark", V(s * (R + 0.012), C + 0.02, -s * 5.1), V(0, 0, -s), Y, w=1.5, vary=2, side=0, off=0.02)
        decal(m, "data", V(s * (R - 0.055), C - 0.42, -s * 5.1), V(0, 0.0, -s), V(s * 0.30, 1, 0), w=1.5, vary=2, side=0, off=0.012)
        decal(m, "tank", V(s * (R + 0.012), C + 0.02, s * 3.4), V(0, 0, -s), Y, w=3.4, side=0, off=0.02)
        decal(m, "graffiti", V(s * (R - 0.09), C - 0.55, s * 1.0 - s * 3.0), V(0, 0, -s), V(s * 0.39, 1, 0), w=3.6, h=0.75, vary=3, side=1 + s, mat="graffiti", off=0.035)
        for d in (-1, 1):
            decal(m, "placard", V(s * 1.50, 1.60, d * 6.3), V(0, 0, -s), Y, w=0.28, side=0)
            m.add(box(V(s * 1.485, 1.60, d * 6.3), (0.02, 0.30, 0.30)), "alu", lod=1)
        z = 0.0
        x = s * (R + 0.10)
        if level > 0:  # ladder up the middle, bent over the shell
            a = np.radians(np.linspace(-38, 62, 9))
            for g in (-1, 1):
                m.add(tube(np.column_stack([s * (R + 0.10) * np.cos(a), C + (R + 0.10) * np.sin(a), np.full(9, g * 0.24)]), 0.022, 6), "paint", uv2=(0.1, 1.0), small=False)
            for q in np.radians(np.linspace(-36, 60, 8)):
                p = V(s * (R + 0.10) * math.cos(q), C + (R + 0.10) * math.sin(q), 0)
                m.add(cyl(p - Z * 0.24, p + Z * 0.24, 0.012, 6), "paint", uv2=(0.1, 1.0), lod=2)
            m.add(cyl(V(s * 1.42, 1.0, -0.24), V(s * 1.42, 1.75, -0.24), 0.022, 6), "paint", uv2=(0.1, 1.0))
            m.add(cyl(V(s * 1.42, 1.0, 0.24), V(s * 1.42, 1.75, 0.24), 0.022, 6), "paint", uv2=(0.1, 1.0))
        # platform at the dome and its railing
        m.add(box(V(s * 0.88, C + R - 0.12, 0), (0.62, 0.035, 2.3)), "galv", small=False)
        if level > 0:
            r = [V(s * 1.17, C + R - 0.10, -1.12), V(s * 1.17, C + R + 0.86, -1.12), V(s * 1.17, C + R + 0.86, 1.12), V(s * 1.17, C + R - 0.10, 1.12)]
            m.add(tube(K.bent(r, 0.08, 3), 0.018, 6), "paint", uv2=(0.1, 1.0), small=False)
            m.add(tube([V(s * 1.17, C + R + 0.40, -1.12), V(s * 1.17, C + R + 0.40, 1.12)], 0.014, 6), "paint", uv2=(0.1, 1.0), small=False)
        # long hand rail along the shell
        if level == 2:
            m.add(tube([V(s * (R * 0.94 + 0.09), C - 0.50, -H + 0.7), V(s * (R * 0.94 + 0.09), C - 0.50, H - 0.7)], 0.016, 6), "paint", uv2=(0.1, 1.0), small=False)
            for i in range(9):
                zz = -H + 0.8 + i * (2 * H - 1.6) / 8
                m.add(cyl(V(s * R * 0.92, C - 0.50, zz), V(s * (R * 0.94 + 0.09), C - 0.50, zz), 0.012, 5), "paint", uv2=(0.1, 1.0))
        for d in (-1, 1):
            m.add(box(V(s * 1.12, 1.15, d * 6.75), (0.76, 0.04, 1.5)), "galv", small=False)
            m.paint(box(V(s * 1.46, 1.08, d * 6.75), (0.06, 0.20, 1.55)), 1.0, small=False)
            if level > 0:
                m.add(tube(K.bent([V(s * 1.44, 1.15, d * 6.05), V(s * 1.44, 2.05, d * 6.05), V(s * 1.44, 2.05, d * 7.45), V(s * 1.44, 1.15, d * 7.45)], 0.08, 3), 0.016, 6), "paint", uv2=(0.1, 1.0), small=False)
    m.add(cyl(V(0, C + R - 0.05, 0), V(0, C + R + 0.22, 0), 0.52, 24, bevel=0.03), "paint", uv2=(0.5, 1.0), small=False)
    m.add(cyl(V(0, C + R + 0.20, 0), V(0, C + R + 0.27, 0), 0.60, 24, bevel=0.02), "paint", uv2=(0.5, 1.0), small=False)
    if level == 2:
        m.many(bolts([V(0.54 * math.cos(a), C + R + 0.27, 0.54 * math.sin(a)) for a in np.linspace(0, 2 * np.pi, 13)[:-1]], Y, 0.022, 0.03), "rust")
        for x, z, r, h in ((0.2, 0.15, 0.09, 0.25), (-0.22, 0.1, 0.07, 0.32), (0.0, -0.25, 0.08, 0.2)):
            m.add(cyl(V(x, C + R + 0.25, z), V(x, C + R + 0.27 + h, z), r, 10, bevel=0.02), "rust")
        for z in (-0.85, 0.85):
            m.add(cyl(V(0, C + R - 0.03, z), V(0, C + R + 0.20, z), 0.10, 10, bevel=0.02), "rust")
    m.add(cyl(V(0, C - R - 0.18, 0), V(0, C - R + 0.05, 0), 0.16, 12), "under")
    for d in (-1, 1):  # stub sill, saddle, head shield
        m.add(box(V(0, 1.02, d * (H - 1.55)), (0.40, 0.42, 3.4)), "under", small=False, rust=0.3)
        for g in (-0.35, 0.35):
            o = outline([(-1.05, 1.12), (1.05, 1.12), (1.28, 1.95), (1.05, 1.62), (0.7, 1.38), (0.3, 1.24), (-0.3, 1.24), (-0.7, 1.38), (-1.05, 1.62), (-1.28, 1.95)])
            m.paint(plate(o, 0.05, V(0, 0, d * 5.95 + g), Z, Y), 1.0, small=False)
        m.paint(box(V(0, 1.12, d * (H + 0.02)), (2.9, 0.24, 0.10)), 1.0, small=False)
        coupler(m, d * (H + 0.05), d)
        freight_truck(m, d * 5.95)
        if level > 0:
            m.add(tube(K.bent([V(-1.40, 1.2, d * (H + 0.02)), V(-1.40, 2.05, d * (H + 0.02)), V(1.40, 2.05, d * (H + 0.02)), V(1.40, 1.2, d * (H + 0.02))], 0.08, 3), 0.016, 6), "paint", uv2=(0.1, 1.0), small=False)
        ladder(m, V(-d * 1.2, 0, d * (H + 0.06)), V(0, 0, d), 0.55, 1.1, pitch=0.28, zone=1.0)
    brake_wheel(m, V(0.75, 1.75, H + 0.04), 1)
    return m


def gondola(level, coal=False):
    """Open car: low sides (scrap, camp) or high tub with a load of coal."""
    m = Model(level)
    H, Y0 = 7.6, 1.05
    Y1 = 3.42 if coal else 2.42
    t = 0.10
    for s in (-1, 1):
        side_panel(m, s, -H, H, Y0, Y1, W, 1.27, 0.09, 0.20, 0.09)
        P = [V(s * (W - t), FLOOR if not coal else Y1 - 0.9, -H), V(s * (W - t), FLOOR if not coal else Y1 - 0.9, H), V(s * (W - t), Y1, H), V(s * (W - t), Y1, -H)]
        m.paint(quad(*(P if s > 0 else [P[1], P[0], P[3], P[2]]), 8 if level == 2 else 1, 2 if level == 2 else 1), 1.0, small=False, cull=False, rust=0.6)
        m.paint(box(V(s * (W - 0.03), Y1 + 0.02, 0), (0.20, 0.13, 2 * H + 0.1)), small=False)
        m.paint(box(V(s * W, Y0 - 0.02, 0), (0.13, 0.22, 2 * H)), small=False)
        decal(m, "mark", V(s * (W + 0.093), Y1 - 0.42, -s * 5.05), V(0, 0, -s), Y, w=1.6, vary=2)
        decal(m, "data", V(s * (W + 0.093), Y0 + 0.40, -s * 5.05), V(0, 0, -s), Y, w=1.6, vary=2)
        if coal:
            decal(m, "name", V(s * (W + 0.093), Y1 - 0.45, s * 1.5), V(0, 0, -s), Y, w=6.2, vary=2)
        decal(m, "graffiti", V(s * (W + 0.093), (Y0 + Y1) / 2 - 0.02 - (0.15 if coal else 0), s * 1.8), V(0, 0, -s), Y, w=5.0 if coal else 4.2, h=1.25 if coal else 1.0, vary=3, side=1 + s, mat="graffiti")
        ladder(m, V(s * (W + 0.03), 0, s * (H - 0.33)), V(s, 0, 0), 0.75, Y1 - 0.1)
    for d in (-1, 1):
        z = d * H
        P = ribs(Y1 - Y0, 0.45, 0.10, 0.24, 0.07) if level > 0 else [(0, 0), (Y1 - Y0, 0)]
        m.add(profile_sheet(P, (V(-W, Y0, z), Y, V(0, 0, d)), V(2 * W, 0, 0), 3 if level == 2 else 1), "paint", uv2=(0.5, 0.0), small=False, cull=False)
        p = [V(-W, Y0, z - d * t), V(W, Y0, z - d * t), V(W, Y1, z - d * t), V(-W, Y1, z - d * t)]
        m.paint(quad(*(p if d < 0 else [p[1], p[0], p[3], p[2]]), 3, 2), 1.0, small=False, cull=False, rust=0.6)
        m.paint(box(V(0, Y1 + 0.02, z), (2.98, 0.13, 0.16)), small=False)
        ladder(m, V(-d * (W - 0.33), 0, d * (H + 0.02)), V(0, 0, d), 0.75, Y1 - 0.1)
        coupler(m, d * (H + 0.02), d)
        freight_truck(m, d * 5.85)
    brake_wheel(m, V(0.6, Y1 - 0.45, H + 0.05), 1)
    underframe(m, H, Y0 + 0.05)
    end_sill(m, H, Y0 + 0.07)
    if coal:
        nx, nz = (9, 46) if level == 2 else ((5, 18) if level == 1 else (3, 8))
        rng = np.random.default_rng(3)
        u, v = np.meshgrid(np.linspace(-1, 1, nx), np.linspace(-1, 1, nz))
        hh = Y1 - 0.45 + 0.42 * (1 - u ** 2) * (0.75 + 0.25 * np.sin(v * 9.0)) * np.clip((1 - np.abs(v)) * 6, 0, 1) + rng.normal(size=u.shape) * 0.035 - 0.45 * np.exp(-((v - 0.3) / 0.12) ** 2)
        P = np.column_stack([u.ravel() * (W - t), hh.ravel(), v.ravel() * (H - t)])
        F = []
        for j in range(nz - 1):
            for i in range(nx - 1):
                a = j * nx + i
                F += [[a, a + nx, a + nx + 1], [a, a + nx + 1, a + 1]]
        m.add((P, np.array(F), P[:, [0, 2]]), "coal", small=False, cull=False, angle=70)
    else:
        m.add(quad(V(-W, Y0 + 0.07, H), V(W, Y0 + 0.07, H), V(W, Y0 + 0.07, -H), V(-W, Y0 + 0.07, -H), 5 if level == 2 else 1, 16 if level == 2 else 3), "soil", small=False, cull=False)
    return m


def container(m, y0, zc, L=12.19, zone=0.0, open_end=False, decals=True, base=0.0):
    """Forty-foot box standing on y0; the door end looks to +z."""
    h, w = 2.60, 1.22
    a, b = zc - L / 2, zc + L / 2
    lev = m.level
    for s in (-1, 1):
        P = ribs(L - 0.3, 0.28, 0.07, 0.17, -0.036) if lev > 0 else [(0, 0), (L - 0.3, 0)]
        m.add(profile_sheet([(p, q) for p, q in P], (V(s * w, y0 + 0.15, a + 0.15), Z, V(s, 0, 0)), V(0, h - 0.28, 0), 2 if lev == 2 else 1), "box_paint", uv2=(0.2, zone), small=False, cull=False)
        for y, t in ((y0 + 0.075, 0.15), (y0 + h - 0.06, 0.12)):
            m.add(box(V(s * (w - 0.02), y, zc), (0.07, t, L)), "box_paint", uv2=(0.3, zone), small=False)
        for z in (a + 0.07, b - 0.07):
            m.add(box(V(s * (w - 0.05), y0 + h / 2, z), (0.15, h, 0.14)), "box_paint", uv2=(0.3, zone), small=False)
            if lev > 0:
                for y in (y0 + 0.06, y0 + h - 0.06):
                    m.add(box(V(s * (w - 0.07), y, z), (0.178, 0.13, 0.17)), "rust")
        if decals:
            decal(m, "box_name", V(s * (w + 0.004), y0 + h * 0.60, zc + s * 0.0), V(0, 0, -s), Y, w=6.6, vary=5, side=int(zone), off=0.006, base=1 + int(zone))
            decal(m, "box_id", V(s * (w + 0.004), y0 + h - 0.42, zc - s * (L / 2 - 1.0)), V(0, 0, -s), Y, w=1.1, vary=5, side=int(zone), lod=1, off=0.006, base=1 + int(zone))
            decal(m, "graffiti", V(s * (w + 0.004), y0 + 0.85, zc + s * 2.9), V(0, 0, -s), Y, w=4.0, vary=3, side=(s + 1) // 2 + 2 * int(zone), mat="graffiti", off=0.012, base=1 + int(zone))
    P = ribs(L - 0.2, 0.28, 0.07, 0.17, 0.02) if lev == 2 else [(0, 0), (L - 0.2, 0)]
    m.add(profile_sheet(P, (V(-w, y0 + h - 0.02, a + 0.1), Z, Y), V(2 * w, 0, 0), 2 if lev == 2 else 1), "box_paint", uv2=(0.7, zone), small=False, cull=False)
    P = ribs(2 * w - 0.2, 0.28, 0.07, 0.17, 0.036) if lev > 0 else [(0, 0), (2 * w - 0.2, 0)]
    m.add(profile_sheet(P, (V(-w + 0.1, y0 + 0.15, a + 0.02), X, V(0, 0, -1)), V(0, h - 0.25, 0), 1), "box_paint", uv2=(0.5, zone), small=False, cull=False)
    m.add(box(V(0, y0 + h - 0.07, b - 0.06), (2 * w - 0.2, 0.14, 0.10)), "box_paint", uv2=(0.5, zone), small=False)
    m.add(box(V(0, y0 + 0.07, b - 0.06), (2 * w - 0.2, 0.14, 0.10)), "box_paint", uv2=(0.5, zone), small=False)
    for s in (-1, 1):  # the two doors, open ones folded back along the sides
        g = []
        dm = []
        hh = h - 0.30
        P = ribs(hh, hh / 4, 0.22, 0.34, 0.03) if lev > 0 else [(0, 0), (hh, 0)]
        dm.append((profile_sheet(P, (V(0.02 if s > 0 else -1.10, y0 + 0.15, b - 0.03), Y, Z), V(1.08, 0, 0), 1), "box_paint"))
        dm.append((box(V(s * 0.56, y0 + h / 2, b - 0.055), (1.08, hh, 0.04)), "box_paint"))
        for x in (0.30, 0.80):
            dm.append((cyl(V(s * x, y0 + 0.12, b + 0.035), V(s * x, y0 + h - 0.12, b + 0.035), 0.017, 7), "galv"))
            dm.append((box(V(s * (x + 0.13), y0 + 1.05, b + 0.045), (0.30, 0.035, 0.02)), "galv"))
        for q, mt in dm:
            q = q[:3]
            if open_end:
                q = turn(q, Y, s * -268.0, V(s * 1.16, 0, b - 0.02))
            m.add(q, mt, uv2=(0.5 + 0.1 * s, zone), small=False, cull=False)
    if open_end:
        x, y1 = w - 0.045, y0 + h - 0.06
        n = 10 if lev == 2 else 2
        m.add(quad(V(-x, y0 + 0.16, b), V(x, y0 + 0.16, b), V(x, y0 + 0.16, a + 0.05), V(-x, y0 + 0.16, a + 0.05), 3, n), "plank", uv2=(0.2, 0.0), small=False, cull=False)
        for s in (-1, 1):
            P = ribs(L - 0.3, 0.28, 0.07, 0.17, 0.036) if lev > 0 else [(0, 0), (L - 0.3, 0)]
            m.add(profile_sheet(P, (V(s * x, y0 + 0.16, a + 0.15), Z, V(-s, 0, 0)), V(0, h - 0.28, 0), 3 if lev == 2 else 1), "box_paint", uv2=(0.8, zone), small=False, cull=False, rust=0.4)
        q = quad(V(-x, y1, a), V(x, y1, a), V(x, y1, b), V(-x, y1, b), 2, n)
        m.add(q, "box_paint", uv2=(0.9, zone), small=False, cull=False) if np.cross(q[0][q[1][0][1]] - q[0][q[1][0][0]], q[0][q[1][0][2]] - q[0][q[1][0][0]])[1] < 0 else m.add((q[0], q[1][:, ::-1], q[2]), "box_paint", uv2=(0.9, zone), small=False, cull=False)
        m.add(quad(V(x, y0 + 0.16, a + 0.06), V(-x, y0 + 0.16, a + 0.06), V(-x, y1, a + 0.06), V(x, y1, a + 0.06))[0:1] + (lambda q: (q[1][:, ::-1], q[2]))(quad(V(x, y0 + 0.16, a + 0.06), V(-x, y0 + 0.16, a + 0.06), V(-x, y1, a + 0.06), V(x, y1, a + 0.06))), "box_paint", uv2=(0.9, zone), small=False, cull=False)
    else:
        m.add(quad(V(-w, y0 + 0.02, a), V(w, y0 + 0.02, a), V(w, y0 + 0.02, b), V(-w, y0 + 0.02, b)), "under", small=False)


def loose_container(level, open_end=False):
    m = Model(level)
    container(m, 0.0, 0.0, open_end=open_end)
    return m


def well(level):
    """Well car with two containers one on the other."""
    m = Model(level)
    H, WL = 10.5, 6.25
    Y0 = 0.42
    for s in (-1, 1):
        x = s * 1.36
        side_panel(m, s, -WL - 0.3, WL + 0.3, Y0, 1.62, 1.36, 1.05, 0.05, 0.12, 0.05)
        m.paint(box(V(x, 1.66, 0), (0.17, 0.13, 2 * WL + 1.0)), small=False)
        m.paint(box(V(x - s * 0.02, Y0, 0), (0.22, 0.12, 2 * WL + 0.8)), small=False)
        m.paint(quad(*[V(s * 1.33, Y0, -s * WL), V(s * 1.33, Y0, s * WL), V(s * 1.33, 1.62, s * WL), V(s * 1.33, 1.62, -s * WL)]), small=False, cull=False)
        decal(m, "mark", V(s * 1.415, 1.28, -s * 4.9), V(0, 0, -s), Y, w=1.3, vary=2)
        for d in (-1, 1):  # the sill climbs up to the platform over the truck
            p = outline([(d * (WL + 0.2), Y0), (d * (WL + 0.2), 1.72), (d * (WL + 1.0), 1.72), (d * (WL + 1.9), 1.24), (d * (H - 0.1), 1.24), (d * (H - 0.1), 1.02), (d * (WL + 1.2), 1.02), (d * (WL + 0.7), Y0)])
            m.paint(side_frame(p, [], x - s * 0.03, 0.09, 0.0), small=False)
        ladder(m, V(s * 1.36, 0, s * (H - 0.5)), V(s, 0, 0), 0.55, 1.2, pitch=0.3)
    for i in range(5):
        m.paint(box(V(0, Y0 - 0.02, (i / 4 - 0.5) * 2 * WL), (2.6, 0.12, 0.42)), small=False)
    for d in (-1, 1):
        m.paint(box(V(0, 1.13, d * (WL + (H - WL) / 2 + 0.3)), (2.3, 0.14, H - WL - 0.6)), small=False)
        m.add(box(V(0, 0.95, d * (H - 1.7)), (0.40, 0.34, 3.3)), "under", small=False)
        m.paint(quad(*([V(-1.3, Y0, d * (WL + 0.2)), V(1.3, Y0, d * (WL + 0.2)), V(1.3, 1.3, d * (WL + 0.2)), V(-1.3, 1.3, d * (WL + 0.2))][:: d * -1 if d > 0 else 1])), small=False, cull=False)
        m.paint(box(V(0, 1.06, d * (H - 0.06)), (2.6, 0.26, 0.12)), small=False)
        coupler(m, d * (H + 0.0), d)
        freight_truck(m, d * (H - 1.75))
        if level > 0:
            m.add(tube(K.bent([V(-1.2, 1.2, d * (H - 0.1)), V(-1.2, 2.1, d * (H - 0.1)), V(-0.3, 2.1, d * (H - 0.1)), V(-0.3, 1.2, d * (H - 0.1))], 0.06, 3), 0.016, 6), "paint", uv2=(0.1, 0.0))
    brake_wheel(m, V(0.8, 1.85, H - 0.12), 1)
    m.add(box(V(0.8, 1.5, H - 0.13), (0.07, 0.8, 0.07)), "rust")
    container(m, Y0 + 0.07, 0.0, zone=0.0)
    container(m, Y0 + 0.07 + 2.62, 0.0, zone=1.0)
    return m


def autorack(level):
    """Two-deck auto rack: long, tall, sides of perforated panels, end doors open a crack."""
    m = Model(level)
    H, Y0, Y1 = 13.45, 1.0, 5.55
    x = 1.46
    lev = level
    for s in (-1, 1):
        n = 12
        p = (2 * H - 0.3) / n
        for i in range(n):  # panels between posts: solid rib, grille, solid rib
            z = -H + 0.15 + (i + 0.5) * p
            for k, (y0, y1) in enumerate(((1.36, 2.05), (2.09, 2.78), (2.82, 3.51), (3.55, 4.24), (4.28, 5.05))):
                a, b = z - p / 2 + 0.05, z + p / 2 - 0.05
                P = [V(s * x, y0, b if s > 0 else a), V(s * x, y0, a if s > 0 else b), V(s * x, y1, a if s > 0 else b), V(s * x, y1, b if s > 0 else a)]
                m.add(quad(*P), "grille", uv2=((i * 7 + k * 3) % 17 / 17.0, 1.0), small=False, cull=False) if lev > 0 else None
            m.paint(box(V(s * (x + 0.02), (1.3 + 5.1) / 2, z - p / 2), (0.12, 3.9, 0.11)), 1.0, small=False)
        if lev == 0:
            P = [V(s * x, 1.36, s * H), V(s * x, 1.36, -s * H), V(s * x, 5.05, -s * H), V(s * x, 5.05, s * H)]
            m.add(quad(*P), "grille", uv2=(0.4, 1.0), small=False, cull=False)
        for y in (2.07, 2.80, 3.53, 4.26):
            m.paint(box(V(s * x, y, 0), (0.05, 0.05, 2 * H - 0.3)), 1.0, small=False)
        m.paint(box(V(s * (x - 0.02), 1.22, 0), (0.14, 0.32, 2 * H)), 0.0, small=False)
        m.paint(box(V(s * (x - 0.01), 5.12, 0), (0.12, 0.16, 2 * H)), 1.0, small=False)
        m.paint(box(V(s * (x + 0.02), 3.2, -s * (H - 0.06)), (0.13, 3.9, 0.13)), 1.0, small=False)
        decal(m, "name", V(s * (x + 0.005), 4.66, 0), V(0, 0, -s), Y, w=9.0, vary=2, off=0.012, base=3)
        decal(m, "mark", V(s * (x + 0.055), 1.24, -s * 9.6), V(0, 0, -s), Y, w=1.0, vary=2)
        decal(m, "graffiti", V(s * (x + 0.005), 2.42, s * 5.8), V(0, 0, -s), Y, w=5.4, vary=3, side=1 + s, mat="graffiti", off=0.012, base=3)
        decal(m, "graffiti", V(s * (x + 0.005), 2.42, -s * 4.4), V(0, 0, -s), Y, w=5.4, vary=3, side=5 + s, mat="graffiti", off=0.012, base=3)
        ladder(m, V(s * (x + 0.05), 0, s * (H - 0.35)), V(s, 0, 0), 0.8, 5.0)
        # roof sheets
        a, b = V(s * x, 5.2, -H), V(0, Y1, -H)
        up = np.cross(b - a, Z)
        up = K.unit(up if up[1] > 0 else -up)
        P = ribs(2 * H, 0.75, 0.10, 0.22, 0.03) if lev > 0 else [(0, 0), (2 * H, 0)]
        m.add(profile_sheet(P, (a, Z, up), b - a, 1), "galv", uv2=(0.5, 0.0), small=False, cull=False)
        # inside faces
        P = [V(s * (x - 0.04), 1.36, -s * H), V(s * (x - 0.04), 1.36, s * H), V(s * (x - 0.04), 5.1, s * H), V(s * (x - 0.04), 5.1, -s * H)]
        m.add(quad(*P, 6, 2), "grille", uv2=(0.6, 0.0), small=False, cull=False)
    n = 14 if lev == 2 else 2
    for y in (1.30, 3.22):
        m.add(box(V(0, y, 0), (2 * x - 0.06, 0.07, 2 * H - 0.2)), "rust", small=False, cull=False)
    m.add(quad(V(-x, 5.16, -H), V(x, 5.16, -H), V(x, 5.16, H), V(-x, 5.16, H), 1, n), "under", small=False, cull=False)
    m.add(box(V(0, 1.0, 0), (0.6, 0.46, 2 * H)), "under", small=False, rust=0.3)
    for i in range(9):
        m.add(box(V(0, 1.08, (i / 8 - 0.5) * 2 * (H - 1)), (2.7, 0.16, 0.14)), "under", small=False)
    for d in (-1, 1):
        for s in (-1, 1):  # tri-fold end doors, one side pushed back
            opened = s * d > 0
            q = box(V(s * 0.72, 3.2, d * (H + 0.02)), (1.40, 3.75, 0.05))
            if opened:
                q = turn(q, Y, -s * d * 74.0, V(s * 1.43, 0, d * (H + 0.02)))
            m.paint(q, 1.0, small=False)
        m.paint(box(V(0, 5.1, d * H), (2.9, 0.18, 0.12)), 1.0, small=False)
        m.paint(box(V(0, 1.12, d * (H - 0.02)), (2.9, 0.3, 0.12)), small=False)
        coupler(m, d * (H + 0.05), d)
        freight_truck(m, d * 10.1, r=0.419)
        ladder(m, V(-d * 1.2, 0, d * (H + 0.06)), V(0, 0, d), 0.6, 1.2, pitch=0.3)
    brake_wheel(m, V(0.9, 1.75, H + 0.10), 1)
    return m


def caboose(level):
    """Bay-window crew car, 11 m: two porches, a room with bunks, stove, desk and seats in the bays; doors open."""
    m = Model(level)
    H, B, Y1, PK = 5.6, 4.7, 3.52, 3.98
    x = 1.40
    wins = [(-3.6, 0.7), (3.4, 0.7), (2.2, 0.7)]
    lev = level
    y_w0, y_w1 = 2.02, 2.78
    for s in (-1, 1):
        parts = [(-B, -3.95), (-3.25, -0.95), (0.95, 1.85), (2.55, 3.05), (3.75, B)]
        for a, b in parts:
            m.paint(box(V(s * x, (FLOOR + Y1) / 2, (a + b) / 2), (0.07, Y1 - FLOOR + 0.1, b - a)), small=False)
        for a, b in ((-3.95, -3.25), (1.85, 2.55), (3.05, 3.75)):
            m.paint(box(V(s * x, (FLOOR - 0.05 + y_w0) / 2, (a + b) / 2), (0.07, y_w0 - FLOOR + 0.05, b - a)), small=False)
            m.paint(box(V(s * x, (Y1 + 0.05 + y_w1) / 2, (a + b) / 2), (0.07, Y1 + 0.05 - y_w1, b - a)), small=False)
            for e, z in ((0.05, a + 0.02), (0.05, b - 0.02)):
                m.paint(box(V(s * (x + 0.02), (y_w0 + y_w1) / 2, z), (0.09, y_w1 - y_w0, 0.05)), 1.0)
            for y in (y_w0, y_w1):
                m.paint(box(V(s * (x + 0.02), y, (a + b) / 2), (0.09, 0.05, b - a)), 1.0)
        # the bay
        o = outline([(-0.95, 0), (-0.62, 0.34), (0.62, 0.34), (0.95, 0)])
        for za, zb, xa, xb in ((-0.95, -0.62, 0, 0.34), (0.62, 0.95, 0.34, 0)):
            for y0, y1 in ((FLOOR - 0.05, 1.95), (2.85, Y1 + 0.05)):
                p = [V(s * (x + xa), y0, za), V(s * (x + xb), y0, zb), V(s * (x + xb), y1, zb), V(s * (x + xa), y1, za)]
                q = quad(*(p if s < 0 else [p[1], p[0], p[3], p[2]]))
                m.paint(q, small=False, cull=False)
                m.paint((q[0] - V(s * 0.03, 0, 0), q[1][:, ::-1], q[2]), 1.0, small=False, cull=False)
        for y0, y1 in ((FLOOR - 0.05, 1.95), (2.85, Y1 + 0.05)):
            m.paint(box(V(s * (x + 0.34), (y0 + y1) / 2, 0), (0.05, y1 - y0, 1.28)), small=False)
        for z in (-0.62, 0.0, 0.62):
            m.paint(box(V(s * (x + 0.34), 2.4, z), (0.06, 0.95, 0.06)), 1.0, small=False)
        for y in (FLOOR - 0.05, Y1 + 0.05):
            P, F, T = plate(np.column_stack([o[:, 0], o[:, 1]]), 0.05, V(s * x, y - 0.025, 0), Y, V(s, 0, 0))
            m.paint((P, F, T), small=False)
        decal(m, "caboose", V(s * (x + 0.04), 1.62, -2.4), V(0, 0, -s), Y, w=2.6, off=0.006)
        decal(m, "graffiti", V(s * (x + 0.04), 1.60, 2.8), V(0, 0, -s), Y, w=2.9, h=0.75, vary=3, side=1 + s, mat="graffiti", off=0.006)
        # inner lining
        for a, b in parts:
            p = [V(s * (x - 0.05), FLOOR, a), V(s * (x - 0.05), FLOOR, b), V(s * (x - 0.05), Y1, b), V(s * (x - 0.05), Y1, a)]
            m.add(quad(*(p if s > 0 else [p[1], p[0], p[3], p[2]]), 2, 3), "plank", uv2=(0.3, 1.0), small=False, cull=False, lod=1)
    for d in (-1, 1):
        for s in (-1, 1):
            m.paint(box(V(s * (0.42 + (x - 0.42) / 2), (FLOOR + Y1) / 2, d * B), (x - 0.42, Y1 - FLOOR + 0.1, 0.07)), small=False)
        m.paint(box(V(0, 3.40, d * B), (0.86, 0.36, 0.07)), small=False)
        q = turn(box(V(0, 2.16, d * B), (0.80, 2.04, 0.045)), Y, d * 105.0, V(-0.42, 0, d * B)) if d > 0 else turn(box(V(0, 2.16, d * B), (0.80, 2.04, 0.045)), Y, 70.0, V(-0.42, 0, d * B))
        m.paint(q, 1.0, small=False)
        # porch
        m.add(box(V(0, FLOOR - 0.04, d * (B + 0.5)), (2.8, 0.07, 1.0)), "galv", small=False)
        for s in (-1, 1):
            m.add(cyl(V(s * 1.33, FLOOR, d * (H - 0.05)), V(s * 1.33, 3.60, d * (H - 0.05)), 0.025, 8), "paint", uv2=(0.1, 1.0), small=False)
            m.add(tube(K.bent([V(s * 1.33, FLOOR + 0.05, d * (H - 0.05)), V(s * 1.33, FLOOR + 0.98, d * (H - 0.05)), V(s * 0.40, FLOOR + 0.98, d * (H - 0.05)), V(s * 0.40, FLOOR + 0.05, d * (H - 0.05))], 0.08, 3), 0.02, 7), "paint", uv2=(0.1, 1.0), small=False)
            m.add(tube([V(s * 1.33, FLOOR + 0.52, d * (H - 0.05)), V(s * 0.40, FLOOR + 0.52, d * (H - 0.05))], 0.015, 6), "paint", uv2=(0.1, 1.0), lod=1, small=False)
            for i in range(3):  # steps on both sides of the porch
                m.add(box(V(s * (1.32 + 0.0 * i), 0.42 + i * 0.26, d * (B + 0.52)), (0.30, 0.03, 0.72)), "galv", small=False)
            for z in (0.14, 0.90):
                m.paint(box(V(s * 1.30, 0.75, d * (B + z)), (0.34, 0.80, 0.03)), 1.0, small=False)
        coupler(m, d * (H + 0.0), d)
        freight_truck(m, d * 3.55, r=0.419, base=1.7)
        m.paint(box(V(0, 0.98, d * (H - 0.05)), (2.8, 0.26, 0.10)), small=False)
    brake_wheel(m, V(0.85, FLOOR + 0.98, H - 0.05), 1)
    # roof, rounded
    a = np.radians(np.linspace(180, 0, 9 if lev else 5))
    P = np.column_stack([(x + 0.10) * np.cos(a), Y1 + (PK - Y1) * np.sin(a) ** 0.9])
    m.add(profile_sheet(P, (V(0, 0, -H - 0.05), X, Y), V(0, 0, 2 * H + 0.1), 4), "galv", uv2=(0.5, 0.0), small=False, cull=False, angle=50)
    q = profile_sheet(P - [0, 0.05], (V(0, 0, -H - 0.05), X, Y), V(0, 0, 2 * H + 0.1), 6)
    m.add((q[0], q[1][:, ::-1], q[2]), "plank", uv2=(0.6, 1.0), small=False, cull=False)
    for d in (-1, 1):
        o = np.vstack([P, [[x, Y1], [-x, Y1]]])
        m.paint(plate(outline(o.tolist()), 0.05, V(0, 0, d * B - 0.025), Z, Y), small=False)
    m.add(cyl(V(-0.85, 3.3, 3.95), V(-0.85, 4.45, 3.95), 0.075, 10), "rust", small=False)
    m.add(lathe([(0, 0), (0, 0.14), (0.10, 0.02), (0.10, 0)], V(-0.85, 4.46, 3.95), Y, 10), "rust")
    m.add(box(V(0, FLOOR - 0.03, 0), (2 * x - 0.04, 0.06, 2 * B)), "under", small=False)
    m.add(quad(V(-x, FLOOR + 0.005, B), V(x, FLOOR + 0.005, B), V(x, FLOOR + 0.005, -B), V(-x, FLOOR + 0.005, -B), 4, 12 if lev == 2 else 2), "plank", uv2=(0.2, 0.0), small=False, cull=False)
    for d in (-1, 1):
        for s in (-1, 1):
            p = [V(s * 0.42, FLOOR, d * (B - 0.045)), V(s * (x - 0.05), FLOOR, d * (B - 0.045)), V(s * (x - 0.05), Y1, d * (B - 0.045)), V(s * 0.42, Y1, d * (B - 0.045))]
            m.add(quad(*(p if s * d < 0 else [p[1], p[0], p[3], p[2]])), "plank", uv2=(0.4, 0.0), small=False, cull=False)
    underframe(m, B + 0.3, FLOOR - 0.05)
    if lev == 2:  # bunks, stove, desk, seats in the bays
        for y in (FLOOR + 0.42, FLOOR + 1.35):
            m.add(box(V(1.0, y, -3.4), (0.72, 0.06, 1.95)), "timber", small=False, cull=False)
            m.add(box(V(1.0, y + 0.10, -3.4), (0.68, 0.14, 1.90), 0.05), "cloth", small=False, cull=False)
        for z in (-4.38, -2.42):
            m.add(box(V(0.66, FLOOR + 0.8, z), (0.06, 1.6, 0.06)), "timber", small=False)
        m.add(cyl(V(-0.85, FLOOR + 0.18, 3.95), V(-0.85, FLOOR + 0.85, 3.95), 0.26, 16, bevel=0.03), "rust", small=False)
        m.add(cyl(V(-0.85, FLOOR + 0.85, 3.95), V(-0.85, 3.4, 3.95), 0.07, 10), "rust", small=False)
        for q in (0.8, 2.4, 3.9, 5.5):
            m.add(cyl(V(-0.85 + 0.2 * math.cos(q), FLOOR, 3.95 + 0.2 * math.sin(q)), V(-0.85 + 0.2 * math.cos(q), FLOOR + 0.2, 3.95 + 0.2 * math.sin(q)), 0.02, 6), "rust")
        m.add(box(V(-1.05, FLOOR + 0.74, -3.2), (0.58, 0.05, 1.5)), "timber", small=False, cull=False)
        for z in (-3.88, -2.52):
            m.add(box(V(-1.05, FLOOR + 0.36, z), (0.54, 0.72, 0.05)), "timber", small=False)
        for s in (-1, 1):
            m.add(box(V(s * 1.28, FLOOR + 0.46, 0), (0.50, 0.12, 0.62), 0.05), "seat", small=False, cull=False)
            m.add(box(V(s * 1.28, FLOOR + 0.20, 0), (0.36, 0.40, 0.42)), "under", small=False)
            m.add(box(V(s * 1.28, FLOOR + 0.80, 0.33), (0.48, 0.62, 0.10), 0.04), "seat", small=False, cull=False)
        m.add(box(V(1.08, FLOOR + 0.55, 2.55), (0.50, 1.10, 0.9)), "galv", small=False)
    return m


def engine(level):
    """Six-axle road engine, 22.4 m: wide nose with a door, cab to walk into, long hood with grilles, fans, flared radiators, walkways with railings. The nose looks to +z."""
    m = Model(level)
    lev = level
    H = 11.0
    DK = 1.62                     # walkway height
    hw = 0.86                     # half width of the hood
    ht = 4.30
    yel, gry = 0.0, 1.0
    # deck, side sill, pilots
    m.add(box(V(0, DK - 0.05, 0), (3.06, 0.10, 2 * H)), "galv", small=False, uv2=(0.3, 0.0))
    for s in (-1, 1):
        m.paint(box(V(s * 1.50, DK - 0.22, 0), (0.10, 0.42, 2 * H - 1.7)), yel, small=False)
        m.add(box(V(s * 1.555, DK - 0.40, 0), (0.012, 0.055, 2 * H - 1.8)), "white_line", small=False, cast=False)
    m.add(box(V(0, 1.24, 0), (1.5, 0.66, 2 * H - 1.2)), "under", small=False)
    for d in (-1, 1):
        o = outline([(-1.42, 0.62), (1.42, 0.62), (1.42, DK), (-1.42, DK)])
        m.paint(plate(o, 0.08, V(0, 0, d * (H - 0.02) - (0.08 if d > 0 else 0)), Z, Y), gry, small=False)
        # plough
        p = [V(-1.42, 0.12, d * (H - 0.02)), V(0, 0.12, d * (H + 0.42)), V(0, 0.62, d * (H + 0.16)), V(-1.42, 0.66, d * (H - 0.02))]
        for s in (-1, 1):
            q = [a * [-s, 1, 1] for a in p]
            k = quad(*q, 3, 2)
            nz = np.cross(k[0][k[1][0][1]] - k[0][k[1][0][0]], k[0][k[1][0][2]] - k[0][k[1][0][0]])[2]
            f = k[1] if nz * d > 0 else k[1][:, ::-1]
            m.add((k[0], f, k[2]), "under", small=False, cull=False)
            m.add((k[0] - V(0, 0, d * 0.03), f[:, ::-1], k[2]), "under", small=False, cull=False)
        m.add(box(V(0, 0.86, d * (H + 0.02)), (0.9, 0.44, 0.10), 0.03), "under", small=False)
        coupler(m, d * (H + 0.04), d, 0.87)
        if lev > 0:
            for s in (-1, 1):
                for i, x in enumerate((0.95, 1.05, 1.15)):
                    m.add(tube(K.curve([V(s * x, 1.02, d * H), V(s * x, 0.80, d * (H + 0.16)), V(s * x, 0.52, d * (H + 0.08))], 7), 0.018, 6), "rubber", lod=2)
                # corner steps
                for i in range(4):
                    m.add(box(V(s * 1.30, 0.36 + i * 0.30, d * (H - 0.62)), (0.42, 0.035, 0.62)), "galv", small=False)
                for z in (0.30, 0.95):
                    m.paint(box(V(s * 1.30, 0.86, d * (H - z)), (0.44, 1.10, 0.035)), gry, small=False)
                # end railing
                m.add(tube(K.bent([V(s * 1.44, DK, d * (H - 0.06)), V(s * 1.44, DK + 1.02, d * (H - 0.06)), V(s * 0.46, DK + 1.02, d * (H - 0.06)), V(s * 0.46, DK, d * (H - 0.06))], 0.07, 3), 0.019, 7), "white_line", small=False)
                m.add(tube([V(s * 1.44, DK + 0.52, d * (H - 0.06)), V(s * 0.46, DK + 0.52, d * (H - 0.06))], 0.014, 6), "white_line", small=False)
                m.add(tube([V(s * 1.50, 0.75, d * (H - 0.98)), V(s * 1.50, DK + 1.02, d * (H - 0.98))], 0.019, 7), "white_line", small=False)
        for s in (-1, 1):
            m.add(cyl(V(s * 1.12, DK - 0.20, d * (H + 0.02)), V(s * 1.12, DK - 0.20, d * (H + 0.09)), 0.10, 14, bevel=0.015), "rust", lod=1)
            m.add(cyl(V(s * 1.12, DK - 0.20, d * (H + 0.085)), V(s * 1.12, DK - 0.20, d * (H + 0.095)), 0.08, 14), "lamp", uv2=(0.0, 0.0), lod=1)
    # trucks and the fuel tank between them
    for d in (-1, 1):
        freight_truck_6(m, d * 6.95)
    o = outline([(-1.42, 0.62, 0.22), (-1.05, 0.26, 0.12), (1.05, 0.26, 0.12), (1.42, 0.62, 0.22), (1.42, 1.22, 0.10), (-1.42, 1.22, 0.10)], 0, 4)
    m.add(plate(o, 5.6, V(0, 0, -2.8), Z, Y, 0.04 if lev == 2 else 0.0), "under", small=False, rust=0.2)
    for s in (-1, 1):
        m.add(cyl(V(s * 1.12, 1.34, -2.2), V(s * 1.12, 1.34, 1.6), 0.17, 12, bevel=0.04), "under", small=False)
        if lev == 2:
            m.add(cyl(V(s * 1.43, 0.95, 1.9), V(s * 1.50, 0.95, 1.9), 0.09, 12), "rust")
            for z in (-1.8, 0.0, 1.8):
                m.add(box(V(s * 1.42, 0.74, z), (0.03, 0.9, 0.09)), "rust")
    # long hood
    z0, z1 = -10.2, 5.05
    prof = outline([(-hw, DK), (hw, DK), (hw, ht - 0.12, 0.0), (hw - 0.16, ht, 0.0), (-hw + 0.16, ht, 0.0), (-hw, ht - 0.12, 0.0)])
    m.paint(plate(prof, z1 - z0, V(0, 0, z0), Z, Y), yel, small=False)
    if lev > 0:
        for s in (-1, 1):  # doors with latches and hinges
            n = 17
            for i in range(n):
                z = z0 + 0.55 + i * 0.86
                if z > 1.9 or -9.9 < z < -7.6:
                    continue
                m.paint(box(V(s * (hw + 0.012), DK + 0.98, z + 0.38), (0.028, 1.62, 0.76)), yel, small=False)
                if lev == 2:
                    m.add(box(V(s * (hw + 0.035), DK + 1.0, z + 0.70), (0.025, 0.12, 0.05)), "rust")
                    for y in (0.35, 0.98, 1.6):
                        m.paint(box(V(s * (hw + 0.03), DK + y, z + 0.02), (0.03, 0.10, 0.05)), yel)
            m.paint(box(V(s * (hw + 0.02), DK + 1.92, -3.4), (0.04, 0.05, 11.2)), yel, small=False)
            # filter grilles behind the cab, dynamic brake grille, radiator intake
            for a, b, y0, y1 in ((2.35, 4.75, 3.05, 4.02), (-2.2, 0.6, 3.40, 4.02), (-9.85, -7.0, 2.7, 3.70)):
                m.add(box(V(s * (hw + 0.018), (y0 + y1) / 2, (a + b) / 2), (0.05, y1 - y0, b - a)), "grille", uv2=(0.2, 0.0), small=False)
                for y in (y0, y1):
                    m.paint(box(V(s * (hw + 0.025), y, (a + b) / 2), (0.075, 0.05, b - a + 0.05)), yel, small=False)
    # flared radiator housing at the tail
    fl = outline([(-hw, 3.72), (hw, 3.72), (1.42, 4.02), (1.42, 4.42), (-1.42, 4.42), (-1.42, 4.02)])
    m.paint(plate(fl, 3.3, V(0, 0, -10.05), Z, Y), yel, small=False)
    for s in (-1, 1):
        m.add(box(V(s * 1.425, 4.22, -8.4), (0.03, 0.30, 3.1)), "grille", uv2=(0.2, 0.0), small=False)
    for z in (-9.25, -7.75):
        m.add(cyl(V(0, 4.42, z), V(0, 4.54, z), 0.66, 28, bevel=0.02), "paint", uv2=(0.2, gry), small=False)
        m.add(cyl(V(0, 4.535, z), V(0, 4.548, z), 0.60, 28), "grille", uv2=(0.7, 0.0), small=False)
    # dynamic brake hump and its fans, exhaust, access hatches
    m.paint(box(V(0, ht + 0.06, -0.8), (1.52, 0.24, 3.2), 0.05), yel, small=False)
    for z in (-1.6, 0.0):
        m.add(cyl(V(0, ht + 0.17, z), V(0, ht + 0.29, z), 0.60, 26, bevel=0.02), "paint", uv2=(0.2, gry), small=False)
        m.add(cyl(V(0, ht + 0.285, z), V(0, ht + 0.297, z), 0.54, 26), "grille", uv2=(0.7, 0.0), small=False)
    m.add(box(V(0, ht + 0.12, -4.0), (0.62, 0.34, 1.05), 0.10), "rust", small=False, rust=0.6)
    m.add(box(V(0, ht + 0.295, -4.0), (0.40, 0.02, 0.80), 0.06), "under")
    if lev > 0:
        for z in (-5.6, -2.95, 2.6, 3.7):
            m.paint(box(V(0, ht + 0.02, z), (1.1, 0.06, 0.8), 0.03), gry, small=False)
        m.add(box(V(0.45, ht + 0.10, 1.3), (0.10, 0.20, 0.10)), "rust")  # horn: three trumpets
        for i, l in enumerate((0.42, 0.52, 0.36)):
            m.add(lathe([(0, 0.02), (l * 0.7, 0.03), (l, 0.09), (l - 0.01, 0.075), (0.0, 0.0)], V(0.33 + i * 0.12, ht + 0.24, 1.25), V(0, 0.05, 1), 10), "rust")
        m.add(lathe([(0, 0.0), (0, 0.13), (0.06, 0.12), (0.16, 0.08), (0.21, 0.0)], V(-0.55, ht + 0.10, 0.95), Y, 12), "rust")
    # equipment hood behind the cab + cab
    cz0, cz1, cy, ct = 5.05, 7.45, 1.98, 4.55
    cx = 1.50
    t = 0.07
    m.paint(box(V(0, (DK + cy) / 2 + 0.02, (cz0 + cz1) / 2), (2 * cx, cy - DK - 0.04, cz1 - cz0)), yel, small=False)
    wy0, wy1 = 2.98, 3.86
    for s in (-1, 1):  # sides: window opening from 5.95 to 7.2
        x = s * (cx - t / 2)
        m.paint(box(V(x, (cy + ct - 0.35) / 2, (cz0 + 5.95) / 2), (t, ct - 0.35 - cy, 5.95 - cz0)), yel, small=False)
        m.paint(box(V(x, (cy + ct - 0.35) / 2, (7.2 + cz1) / 2), (t, ct - 0.35 - cy, cz1 - 7.2)), yel, small=False)
        m.paint(box(V(x, (cy + wy0) / 2, 6.575), (t, wy0 - cy, 1.25)), yel, small=False)
        m.paint(box(V(x, (wy1 + ct - 0.35) / 2, 6.575), (t, ct - 0.35 - wy1, 1.25)), yel, small=False)
        for y in (wy0, wy1):
            m.add(box(V(s * cx, y, 6.575), (0.09, 0.05, 1.3)), "rubber", small=False)
        m.add(box(V(s * cx, (wy0 + wy1) / 2, 6.6), (0.06, wy1 - wy0, 0.045)), "alu", small=False)
        m.add(box(V(s * (cx + 0.12), (wy0 + wy1) / 2 + 0.05, 7.28), (0.24, 0.5, 0.02)), "dark_glass", lod=1)
        decal(m, "number", V(s * (cx + 0.004), 2.52, 6.55), V(0, 0, -s), Y, w=1.7, vary=2, off=0.006)
        decal(m, "up_long", V(s * (hw + 0.030), DK + 1.22, -1.55), V(0, 0, -s), Y, w=9.0, off=0.018)
        # front and rear cab walls beside the doors
        m.paint(box(V(s * 1.02, (cy + ct - 0.35) / 2, cz0 + t / 2), (0.92, ct - 0.35 - cy, t)), yel, small=False) if s > 0 else None
    m.paint(box(V(-1.42, (cy + ct - 0.35) / 2, cz0 + t / 2), (0.12, ct - 0.35 - cy, t)), yel, small=False)
    m.paint(box(V(-0.29, (cy + ct - 0.35) / 2, cz0 + t / 2), (0.62, ct - 0.35 - cy, t)), yel, small=False)
    m.paint(box(V(-0.98, 4.10, cz0 + t / 2), (0.78, 0.22, t)), yel, small=False)
    q = turn(box(V(-0.98, 3.0, cz0 + 0.02), (0.74, 2.0, 0.045)), Y, 100.0, V(-1.36, 0, cz0 + 0.02))
    m.paint(q, yel, small=False)
    # windshield wall: sloped, two panes and pillars
    zb, zt = cz1 + 0.02, cz1 - 0.30
    for xa, xb in ((-1.46, -1.28), (-0.09, 0.09), (1.28, 1.46)):
        P = [V(xa, wy0 - 0.05, zb), V(xb, wy0 - 0.05, zb), V(xb, ct - 0.32, zt), V(xa, ct - 0.32, zt)]
        m.paint(quad(*P), yel, small=False, cull=False)
        q = quad(*P)
        m.add((q[0] - V(0, 0, 0.05), q[1][:, ::-1], q[2]), "dash", small=False, cull=False)
    m.paint(quad(V(-1.46, wy1 + 0.06, zb - (wy1 + 0.11 - wy0) * 0.26), V(1.46, wy1 + 0.06, zb - (wy1 + 0.11 - wy0) * 0.26), V(1.46, ct - 0.32, zt), V(-1.46, ct - 0.32, zt)), yel, small=False, cull=False)
    for s in (-1, 1):
        a, b = 0.09, 1.28
        yb, yt = wy0 - 0.02, wy1 + 0.06
        zz = lambda y: zb - (y - wy0 + 0.05) * 0.26 - 0.02
        m.add(quad(*[V(xx, y, zz(y)) for xx, y in ((min(s * a, s * b), yb), (max(s * a, s * b), yb), (max(s * a, s * b), yt), (min(s * a, s * b), yt))]), "dark_glass", uv2=(0.3 + 0.2 * s, 1.0), small=False, cull=False) if s > 0 else None
    m.paint(box(V(0, (cy + wy0) / 2, cz1 - 0.03), (2 * cx, wy0 - cy, t)), yel, small=False)
    # cab roof
    rf = outline([(-cx - 0.02, ct - 0.36), (cx + 0.02, ct - 0.36), (cx - 0.18, ct - 0.06), (cx - 0.5, ct), (-cx + 0.5, ct), (-cx + 0.18, ct - 0.06)])
    m.paint(plate(rf, cz1 - cz0 - 0.25, V(0, 0, cz0), Z, Y), gry, small=False)
    m.paint(box(V(0, ct - 0.14, cz1 - 0.28), (1.7, 0.34, 0.30), 0.04), yel, small=False)
    for x in (-0.12, 0.12):
        m.add(cyl(V(x, ct - 0.12, cz1 - 0.14), V(x, ct - 0.12, cz1 - 0.10), 0.10, 16), "lamp", uv2=(0.0, 0.0), lod=1)
    for s in (-1, 1):
        decal(m, "board", V(s * 0.56, ct - 0.12, cz1 - 0.125), V(1, 0, 0), Y, w=0.52, vary=2, off=0.01)
    # nose: wide, sloping, with a door
    zn = 9.35
    nb = [(cz1 - 0.02, wy0 - 0.04), (zn - 0.42, 2.92), (zn - 0.10, 2.66), (zn, 2.35), (zn, DK), (cz1 - 0.02, DK)]
    sec = outline([(p, q) for p, q in nb])
    for s in (-1, 1):
        m.paint(side_frame(sec, [], s * 1.36, 0.06, 0.0), yel, small=False)
    for (pa, qa), (pb, qb) in zip(nb[:4], nb[1:5]):
        q = quad(V(-1.36, qb, pb), V(1.36, qb, pb), V(1.36, qa, pa), V(-1.36, qa, pa), 4 if lev == 2 else 1, 1)
        m.paint(q, yel, small=False, cull=False)
    m.paint(box(V(0.0, 2.18, zn + 0.012), (0.78, 1.06, 0.03), 0.02), yel, small=False)
    if lev == 2:
        m.add(box(V(0.30, 2.15, zn + 0.035), (0.10, 0.03, 0.02)), "rust")
        for s in (-1, 1):
            grab(m, V(s * 0.52, 1.75, zn), V(s * 0.52, 2.45, zn), V(0, 0, 1), "white_line")
    decal(m, "up_short", V(-0.92, 2.22, zn + 0.004), X, Y, w=0.62, off=0.006)
    decal(m, "up_short", V(0.92, 2.22, zn + 0.004), X, Y, w=0.62, off=0.006)
    # cab inside
    m.add(quad(V(-cx + 0.07, cy + 0.006, cz1), V(cx - 0.07, cy + 0.006, cz1), V(cx - 0.07, cy + 0.006, cz0), V(-cx + 0.07, cy + 0.006, cz0), 4, 4), "dash", uv2=(0.5, 0.0), small=False, cull=False)
    m.add(box(V(0, ct - 0.42, (cz0 + cz1) / 2 - 0.05), (2.8, 0.05, 2.0)), "dash", uv2=(0.2, 0.0), small=False, cull=False)
    if lev == 2:
        for s in (-1, 1):
            m.add(box(V(s * 0.95, cy + 0.52, 6.15), (0.50, 0.12, 0.50), 0.06), "seat", small=False, cull=False)
            m.add(box(V(s * 0.95, cy + 0.92, 5.90), (0.48, 0.72, 0.12), 0.05), "seat", small=False, cull=False)
            m.add(cyl(V(s * 0.95, cy, 6.15), V(s * 0.95, cy + 0.48, 6.15), 0.06, 8), "rust", small=False)
        m.add(box(V(0.92, cy + 0.48, 7.02), (0.95, 0.96, 0.62), 0.05), "dash", small=False, cull=False)
        m.add(box(V(0.35, cy + 0.55, 6.55), (0.30, 1.10, 0.80), 0.04), "dash", small=False, cull=False)
        m.add(box(V(-0.92, cy + 0.42, 7.10), (0.95, 0.84, 0.46), 0.05), "dash", small=False, cull=False)
        for i in range(3):
            m.add(cyl(V(0.62 + 0.26 * i, cy + 0.99, 6.95), V(0.62 + 0.26 * i, cy + 1.0, 6.94), 0.09, 12), "dark_glass")
        for i in range(3):
            m.add(cyl(V(0.30, cy + 1.10, 6.35 + 0.18 * i), V(0.22, cy + 1.26, 6.35 + 0.18 * i), 0.014, 6), "rust")
            m.add(lathe([(-0.03, 0), (-0.02, 0.025), (0.02, 0.025), (0.03, 0)], V(0.22, cy + 1.27, 6.35 + 0.18 * i), Y, 8), "rubber")
    # railings along the walkways
    if lev > 0:
        for s in (-1, 1):
            m.add(tube([V(s * 1.49, DK + 1.02, -H + 1.0), V(s * 1.49, DK + 1.02, cz0 - 0.05)], 0.018, 7), "white_line", small=False)
            for i in range(9):
                z = -H + 1.0 + i * (cz0 - 0.05 + H - 1.0) / 8
                m.add(cyl(V(s * 1.49, DK - 0.1, z), V(s * 1.49, DK + 1.04, z), 0.018, 6), "white_line", small=False)
            m.add(tube([V(s * 1.49, DK + 0.55, -H + 1.0), V(s * 1.49, DK + 0.55, cz0 - 0.05)], 0.012, 6), "white_line", small=False, lod=2)
            m.add(tube([V(s * 1.46, DK + 1.02, cz1 + 0.05), V(s * 1.46, DK + 1.02, H - 0.98)], 0.018, 7), "white_line", small=False)
    return m


def freight_truck_6(m, z0, r=0.533):
    """Three-axle engine truck."""
    L = m.level
    zs = [z0 - 1.72, z0, z0 + 1.72]
    for z in zs:
        for s in (-1, 1):
            pr = [(0, 0), (0, 0.10), (0.03, r * 0.6), (0.004, r - 0.012), (0.012, r), (0.10, r + 0.004), (0.112, r + 0.026), (0.134, r + 0.02), (0.134, r * 0.8), (0.10, r * 0.6), (0.14, 0.10), (0.14, 0)]
            m.add(lathe([(-a, b) for a, b in pr], V(s * 0.825, r, z), V(s, 0, 0), 28 if L == 2 else (14 if L == 1 else 10)), "wheel", rust=0.3, angle=30)
        m.add(cyl(V(-0.7, r, z), V(0.7, r, z), 0.10, 10), "rust", lod=2)
        m.add(box(V(0, r + 0.02, z + 0.45), (1.2, 0.66, 0.62), 0.08), "under", lod=2)
    for s in (-1, 1):
        x = s * 1.04
        o = outline([(zs[0] - 0.42, 0.72, 0.06), (zs[0] - 0.42, 0.98, 0.08), (zs[0] + 0.3, 1.00, 0.06), (zs[0] + 0.55, 1.12, 0.08), (zs[2] - 0.55, 1.12, 0.08), (zs[2] - 0.3, 1.00, 0.06), (zs[2] + 0.42, 0.98, 0.08), (zs[2] + 0.42, 0.72, 0.06),
                     (zs[2] - 0.42, 0.68, 0.06), (zs[2] - 0.62, 0.42, 0.10), (z0 + 0.62, 0.42, 0.10), (z0 + 0.40, 0.70, 0.08), (z0 - 0.40, 0.70, 0.08), (z0 - 0.62, 0.42, 0.10), (zs[0] + 0.62, 0.42, 0.10), (zs[0] + 0.42, 0.68, 0.06)], 0, 3)
        holes = []
        if L > 0:
            for c in ((zs[0] + z0) / 2, (zs[2] + z0) / 2):
                holes.append(outline([(c - 0.22, 0.58, 0.05), (c + 0.22, 0.58, 0.05), (c + 0.22, 0.92, 0.05), (c - 0.22, 0.92, 0.05)], 0, 3))
        m.add(side_frame(o, holes, x, 0.16, 0.016 if L == 2 else 0.0), "under", rust=0.2, small=False)
        for z in zs:
            m.add(box(V(x, r + 0.04, z), (0.22, 0.34, 0.36), 0.03), "under", rust=0.2, small=False)
            m.add(cyl(V(x, r, z), V(x + s * 0.17, r, z), 0.12, 14, bevel=0.015), "rust", lod=1)
            if L == 2:
                for g in (-1, 1):
                    t = np.linspace(0, 1, 36)
                    m.add(tube(np.column_stack([x + 0.075 * np.cos(t * 4 * 2 * np.pi), 0.68 + t * 0.27, z + g * 0.30 + 0.075 * np.sin(t * 4 * 2 * np.pi)]), 0.017, 5), "rust", angle=60, cull=False)
                m.add(cyl(V(x + s * 0.12, 0.62, z - 0.42), V(x + s * 0.12, 1.02, z - 0.36), 0.045, 8), "rust")
        if L == 2:
            m.add(cyl(V(x + s * 0.10, 0.88, z0 - 0.95), V(x + s * 0.10, 0.88, z0 - 0.62), 0.10, 10, bevel=0.02), "under")
            m.add(tube(K.curve([V(x + s * 0.12, 1.02, zs[0]), V(x + s * 0.14, 0.92, z0 - 0.6), V(x + s * 0.12, 1.04, z0 + 0.4), V(x + s * 0.12, 1.02, zs[2])], 16), 0.020, 6), "rubber")
    m.add(box(V(0, 0.86, z0), (1.9, 0.30, 1.4), 0.04), "under", small=False)


def loose_truck(level):
    m = Model(level)
    freight_truck(m, 0.0)
    return m


def wheelset(level):
    m = Model(level)
    r = 0.457
    for s in (-1, 1):
        pr = [(0.0, 0.0), (0.0, 0.10), (0.018, 0.12), (0.030, r * 0.62), (0.006, r * 0.80), (0.0, r - 0.012), (0.012, r), (0.095, r + 0.004), (0.108, r + 0.026), (0.132, r + 0.022), (0.134, r * 0.84), (0.098, r * 0.64), (0.105, 0.13), (0.135, 0.11), (0.16, 0.085), (0.16, 0.0)]
        m.add(lathe([(-a, b) for a, b in pr], V(s * 0.825, r, 0), V(s, 0, 0), 28 if level == 2 else 12), "wheel", rust=0.5, angle=30)
        m.add(cyl(V(s * 0.8, r, 0), V(s * 1.06, r, 0), 0.075, 12, bevel=0.01), "rust")
    m.add(cyl(V(-0.7, r, 0), V(0.7, r, 0), 0.082, 12), "rust", small=False)
    return m


def solid(H, w, y0, y1):
    return [[0, (y0 + y1) / 2, 0, 2 * w, y1 - y0, 2 * H]] + [[0, 0.62, d * (H - 1.8), 2.3, 0.8, 2.6] for d in (-1, 1)]


def open_tub(H, floor, y1):
    b = [[0, floor - 0.15, 0, 2.92, 0.30, 2 * H]] + [[s * 1.42, (floor + y1) / 2, 0, 0.14, y1 - floor + 0.1, 2 * H] for s in (-1, 1)] + [[0, (floor + y1) / 2, d * H, 2.92, y1 - floor + 0.1, 0.16] for d in (-1, 1)]
    return b + [[0, 0.62, d * (H - 1.8), 2.3, 0.8, 2.6] for d in (-1, 1)]


def cont_open_boxes(L=12.19):
    return [[0, 0.08, 0, 2.44, 0.16, L], [0, 2.55, 0, 2.44, 0.10, L], [-1.19, 1.3, 0, 0.08, 2.5, L], [1.19, 1.3, 0, 0.08, 2.5, L], [0, 1.3, -L / 2 + 0.04, 2.44, 2.5, 0.08]]


ENGINE_BOXES = [[0, 1.42, 0, 3.06, 0.40, 22.0], [0, 0.72, 0, 2.6, 1.0, 21.2], [0, 2.96, -2.5, 1.80, 2.70, 15.0], [0, 4.2, -8.4, 2.84, 0.5, 3.3], [0, 2.3, 8.38, 2.78, 1.34, 1.86],
                [0, 1.80, 6.25, 3.0, 0.36, 2.4], [0, 4.36, 6.2, 3.0, 0.36, 2.3], [1.465, 3.1, 6.25, 0.07, 2.2, 2.4], [-1.465, 3.1, 6.25, 0.07, 2.2, 2.4], [0, 3.1, 7.40, 3.0, 2.2, 0.10],
                [0.72, 3.1, 5.08, 1.52, 2.2, 0.08], [-0.29, 3.1, 5.08, 0.62, 2.2, 0.08], [0.92, 2.46, 7.02, 0.95, 0.96, 0.62], [-0.92, 2.40, 7.1, 0.95, 0.84, 0.46]]
CAB_BOXES = [[0, 1.05, 0, 2.8, 0.14, 11.2]] + [[s * 1.40, 2.3, z, 0.10, 2.5, l] for s in (-1, 1) for z, l in ((0, 9.4),)] + [[s * 0.90, 2.3, d * 4.7, 0.96, 2.5, 0.10] for s in (-1, 1) for d in (-1, 1)] \
    + [[0, 3.72, 0, 2.9, 0.30, 11.2], [1.0, 1.55, -3.4, 0.72, 0.16, 1.95], [1.0, 2.50, -3.4, 0.72, 0.16, 1.95], [-0.85, 1.55, 3.95, 0.5, 0.9, 0.5], [-1.05, 1.84, -3.2, 0.58, 0.08, 1.5], [1.08, 1.67, 2.55, 0.5, 1.1, 0.9]] \
    + [[s * 1.30, 1.45, 0, 0.45, 0.65, 0.6] for s in (-1, 1)] + [[0, 0.62, d * 3.55, 2.3, 0.7, 2.4] for d in (-1, 1)]

CARS = {
    "boxcar_open": (lambda l: boxcar(l, "open"), {"boxes": boxcar_boxes("open"), "coupled": 8.18}),
    "boxcar_half": (lambda l: boxcar(l, "half"), {"boxes": boxcar_boxes("half"), "coupled": 8.18}),
    "boxcar_shut": (lambda l: boxcar(l, "shut"), {"boxes": solid(7.72, 1.5, 0.95, 4.2), "coupled": 8.18}),
    "hopper": (hopper, {"boxes": solid(7.45, 1.45, 1.45, 4.42), "coupled": 8.0}),
    "tank": (tank, {"boxes": [[0, 1.0, 0, 2.9, 0.4, 15.1], [0, 4.0, 0, 2.3, 0.12, 2.3]] + [[0, 0.62, d * 5.95, 2.3, 0.8, 2.6] for d in (-1, 1)], "cyl": [0, 2.62, 0, 1.44, 14.9], "coupled": 8.03}),
    "gondola": (lambda l: gondola(l, False), {"boxes": open_tub(7.6, 1.12, 2.48), "coupled": 8.06}),
    "coal": (lambda l: gondola(l, True), {"boxes": open_tub(7.6, 2.9, 3.48) + [[0, 2.0, 0, 2.92, 2.16, 15.2]], "coupled": 8.06}),
    "well": (well, {"boxes": [[0, 0.95, 0, 2.86, 1.4, 13.2], [0, 3.1, 0, 2.44, 5.3, 12.19]] + [[0, 1.1, d * 8.5, 2.6, 0.5, 4.0] for d in (-1, 1)] + [[0, 0.6, d * 8.75, 2.3, 0.8, 2.6] for d in (-1, 1)], "coupled": 10.95}),
    "autorack": (autorack, {"boxes": [[0, 1.12, 0, 2.92, 0.42, 26.9], [0, 5.25, 0, 2.92, 0.5, 26.9], [0, 3.22, 0, 2.86, 0.08, 26.6]] + [[s * 1.46, 3.2, 0, 0.12, 3.9, 26.9] for s in (-1, 1)] + [[0, 0.6, d * 10.1, 2.3, 0.8, 2.6] for d in (-1, 1)], "coupled": 13.93}),
    "caboose": (caboose, {"boxes": CAB_BOXES, "coupled": 6.02}),
    "engine": (engine, {"boxes": ENGINE_BOXES, "coupled": 11.48}),
    "container": (lambda l: loose_container(l, False), {"boxes": [[0, 1.3, 0, 2.44, 2.6, 12.19]]}),
    "container_open": (lambda l: loose_container(l, True), {"boxes": cont_open_boxes()}),
    "truck": (loose_truck, {"boxes": [[0, 0.45, 0, 2.2, 0.85, 2.6]]}),
    "wheelset": (wheelset, {"boxes": [[0, 0.457, 0, 1.9, 0.8, 0.6]]}),
}
