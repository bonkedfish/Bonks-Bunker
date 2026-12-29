# car_states.py (D-225) - what has happened to a car: doors, hood, trunk open on their hinges, crashed front or side, flat tyres, standing on blocks, burned out.
# state = {"open": {"door_fl": 60, "hood": 48, "trunk": 62}, "gone": [groups], "flat": ["fl"], "blocks": True, "burned": True, "crash": "front" | "side" | "rear", "steer": deg}
# Depends on: car_kit.py; b = car_body.Body.
import numpy as np
from car_kit import *


def hinges(b, st):
    """Turns the state's open angles into moves of the groups (before the panels are cut)."""
    h, d, m = b.h, b.d, b.m
    for g, deg in st.get("open", {}).items():
        if deg == "slide":  # a van's side door on its rail
            m.pose[g] = [(V(0.085 if g.endswith("l") else -0.085, 0, -0.98),)]
        elif g == "gate":  # back doors, hinged at the sides
            z = float(h.tail.at([(0.5, 1.2)])[0][2]) + 0.03 if "tail" in vars(h) else 0.0
            for name, x, sg in d.get("gate_leaves", []):
                m.pose[name] = [(V(0, 1, 0), -sg * deg, V(x, 0, z))]
        elif g.startswith("door_"):
            dd = next(x for x in d["doors"] if x["name"] == g[5:-1])
            f = np.asarray(dd["f"], float)
            y = 0.55
            s = float(np.interp(y, f[:, 1], f[:, 0]))
            x = float(h.S(np.array([s]), np.array([y]))[0]) - 0.035
            sg = 1 if g.endswith("l") else -1
            m.pose[g] = [(V(0, 1, 0), -sg * deg, V(sg * x, 0, h.L / 2 - s - 0.015))]
        elif g == "hood":
            s = h.X["wind_base"][-1][0] - d.get("cowl", 0.12) - 0.04
            y = float(h.H(np.array([s]), np.array([0.4]))[0]) - 0.02
            m.pose[g] = [(V(1, 0, 0), -deg, V(0, y, h.L / 2 - s))]
        elif g == "trunk":
            if h.two_box:
                y = d.get("gate_hinge_y", d["rail"])
                p = h.tail.at([(0.0, y)])[0]
                m.pose[g] = [(V(1, 0, 0), deg, V(0, y, p[2] + 0.03))]
            else:
                s = h.X["back_base"][-1][0] + 0.10
                y = float(h.D(np.array([s]), np.array([0.3]))[0]) - 0.03
                m.pose[g] = [(V(1, 0, 0), deg, V(0, y, h.L / 2 - s))]
        elif g == "tailgate":
            m.pose[g] = [(V(1, 0, 0), -deg, V(0, d["gate_y"], h.tail.at([(0.0, d["gate_y"])])[0][2] + 0.03))]
    for g in st.get("gone", []):
        m.gone.add(g)


def _wave(P, f, a, seed=0.0):
    x, y, z = P[:, 0] * f + seed, P[:, 1] * f + seed * 1.7, P[:, 2] * f + seed * 2.3
    return a * np.stack([np.sin(y * 1.3 + z * 0.9) + 0.5 * np.sin(z * 2.7 + x), np.sin(x * 1.1 + z * 1.7) + 0.5 * np.sin(x * 2.9 + y), np.sin(x * 1.7 + y * 1.2) + 0.5 * np.sin(y * 3.1 + z)], 1) / 1.5


def _creases(P, a, seed):
    """Folds with sharp ridges, running askew over the panels."""
    out = np.zeros_like(P)
    g = np.random.default_rng(int(seed * 100) + 5)
    for i in range(4):
        d = K.unit(g.normal(size=3))
        t = P @ d * g.uniform(3.0, 6.5) + g.uniform(0, 9)
        out += K.unit(g.normal(size=3)) * (np.abs((t % 2.0) - 1.0) - 0.5)[:, None] * a
    return out


def crash(kind, L, hw, depth=0.55, off=0.35, seed=1.0):
    """Bends the points of a car as a hit does: the zone in front of a line is pushed together, folds and buckles; the rest keeps its shape."""
    def front(P, sg=1.0):
        P = P.copy()
        z = P[:, 2] * sg
        zone = 1.35
        z0 = L / 2 - zone
        t = np.clip((z - z0) / zone, 0, 1.3)
        side = 0.5 + 0.5 * np.tanh((P[:, 0] * np.sign(off or 1) + 0.35) / 0.35) if off else np.ones(len(P))
        push = depth * (0.35 + 0.65 * side)
        k = t * t * (3 - 2 * np.minimum(t, 1))
        nz = z - push * np.where(z > z0, k, 0) * np.clip(0.75 + 0.25 * np.sin(P[:, 0] * 7 + seed), 0.5, 1)
        up = np.clip((P[:, 1] - 0.55) / 0.4, 0, 1)
        fold = np.sin(np.clip((z - z0) / zone, 0, 1) * np.pi) ** 2 * up * push * 0.42 * (1 - 0.3 * np.abs(P[:, 0]))
        w = _wave(P, 5.0, 0.030, seed) + _wave(P, 11.0, 0.016, seed + 2) + _creases(P, 0.035, seed)
        P[:, 0] += w[:, 0] * k + np.sign(P[:, 0]) * 0.05 * k * push / 0.5
        P[:, 1] += fold + w[:, 1] * k - 0.05 * k * push
        P[:, 2] = (nz + w[:, 2] * k) * sg
        return P

    def side(P):
        P = P.copy()
        c = np.array([hw, 0.62, 0.0])
        d2 = ((P[:, 2] - c[2]) / 1.05) ** 2 + ((P[:, 1] - c[1]) / 0.62) ** 2
        g = np.exp(-d2 * 1.4) * np.clip((P[:, 0] + 0.15) / (hw + 0.15), 0, 1) ** 1.5
        w = _wave(P, 6.0, 0.022, seed) + _creases(P, 0.022, seed)
        P[:, 0] -= depth * 0.62 * g
        P += w * np.minimum(g * 2.2, 1)[:, None]
        return P

    return {"front": front, "side": side, "rear": lambda P: front(P, -1.0)}[kind]


def settle(items, b, st, tyre_mat):
    """Lowers the car onto its flat tyres and squashes them; stands a wheelless car on blocks."""
    d = b.d
    L = b.h.L
    w = d["wheel"]
    drop = dict.fromkeys(("fl", "fr", "rl", "rr"), 0.0)
    for k in st.get("flat", []):
        drop[k] = w["R"] - w["rim"] - 0.028
    if st.get("sink"):
        for k in drop:
            drop[k] += st["sink"]
    ar = d["arches"]
    if not any(drop.values()):
        return items
    zf, t = L / 2 - ar[0]["s"], w["track"]
    zr = L / 2 - (d["axle_r"] if "axle_r" in d else ar[1]["s"])
    A = np.array([[t, zf, 1], [-t, zf, 1], [t, zr, 1], [-t, zr, 1]])
    q = np.linalg.lstsq(A, -np.array([drop["fl"], drop["fr"], drop["rl"], drop["rr"]]), rcond=None)[0]
    for it in items:
        P = it[1]
        it[1] = P = P + np.stack([0 * P[:, 0], P[:, 0] * q[0] + P[:, 2] * q[1] + q[2], 0 * P[:, 0]], 1)
        if it[5] == tyre_mat:
            low = np.clip(0.006 - P[:, 1], 0, None)
            cx = (P[:, 0].min() + P[:, 0].max()) / 2
            f = np.clip((0.12 - P[:, 1]) / 0.12, 0, 1)
            P[:, 0] += np.sign(P[:, 0] - cx) * np.minimum(low * 0.9 + 0.0, 0.055) * f
            cz = (P[:, 2].min() + P[:, 2].max()) / 2
            P[:, 2] += np.sign(P[:, 2] - cz) * low * 0.25
            P[:, 1] = np.maximum(P[:, 1], 0.004)
        else:
            P[:, 1] = np.where(P[:, 1] < 0.004, 0.004, P[:, 1])
    return items


def blocks(b, m, h_block=0.20):
    """Concrete blocks and planks under the axles of a car without wheels."""
    d = b.d
    L = b.h.L
    w = d["wheel"]
    g = np.random.default_rng(7)
    y = d.get("pan", d["floor"] - 0.04)
    for a in d["arches"][:2]:
        for sg in (-1, 1):
            z = L / 2 - a["s"] + (0.42 if a is d["arches"][1] else -0.42)
            x = sg * (w["track"] - 0.20)
            top = y
            n = int(np.floor(top / h_block))
            for i in range(n):
                R = K.rot(V(0, 1, 0), g.uniform(-9, 9))
                m.add(K.box((x + g.uniform(-0.015, 0.015), h_block * (i + 0.5), z), (0.40, h_block - 0.004, 0.20), 0.006, R), "box", "blocks", uv2=(0.9, 0.0))
            rest = top - n * h_block
            if rest > 0.015:
                m.add(K.box((x, n * h_block + rest / 2, z), (0.34, rest, 0.24), 0.004, K.rot(V(0, 1, 0), 6)), "plank", "blocks")
