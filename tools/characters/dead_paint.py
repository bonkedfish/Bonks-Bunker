# dead_paint - paints one dead person's atlas (made by dead_atlas) from the pictures of their skin, clothes and hair:
# the skin goes grey, blotched, marbled and livid, wounds open it down to flesh and bone; clothes get bleached, soaked,
# muddy and torn (alpha). Works on flat arrays, one entry per covered texel: its place on the resting body (metres),
# normal, and what it belongs to. Also makes the relief (metres) the normal map is cut from. Patterns are 3D noise on
# the body, so they cross seams. Numbers: dead_people.json. Used by build_dead.py. Depends on: numpy, cast_textures.
import numpy as np

import cast_textures as ct

SKIN, CLOTH = 0.165, 0.075   # median linear brightness of dead skin / of cloth with lum 1 (as bake_zombie_look)
LUM = np.array([0.3, 0.55, 0.15], np.float32)
step = ct.step


def mix(a, b, t):
    return a + (b - a) * (t[:, None] if t.ndim < np.ndim(a) else t)


def col(*c):
    return np.array(c, np.float32)


def ridges(p, size, seed, warp=0.0):
    """Thin branching lines 0..1: where two noise values meet."""
    if warp:
        p = p + (np.stack([ct.cloud(p, size * 1.4, seed + 50 + i, 2) for i in range(3)], 1) - 0.5) * warp
    return 1 - np.abs(2 * ct.cloud(p, size, seed, 1) - 1)


# --- torn cloth -----------------------------------------------------------------------------------------------------

def tear_field(p, t, slits):
    """How far (about metres) a place is from the nearest tear: below 0 = gone. t: the garment's "tear" numbers -
    hem [ragged m, blob m] with cut lists [[axis x | y | z, from, keep +1 above / -1 below], ...], moth (0..1)."""
    f = np.full(len(p), 0.2, np.float32)
    seed = int(t.get("seed", 1))
    rag = (ct.cloud(p, 0.055, seed, 3) - 0.5) * 2
    long_ = (ct.cloud(p * [1, 0.12, 1], 0.030, seed + 3, 2) - 0.5) * 2   # strips hang from a torn hem
    for ax, at, keep, amp in t.get("cut", []):
        q = np.abs(p[:, 0]) if ax == "ax" else p[:, "xyz".index(ax)]
        f = np.minimum(f, (q - at) * keep + amp * (0.45 * rag + 0.75 * long_))
    for c, a, b, ln, wd in slits:   # a slit: centre, direction, normal, half length, half width
        d = p - c
        u, w = d @ a, d @ np.cross(a, b)
        away = np.abs(d @ b)
        r = np.sqrt((u / ln) ** 2 + (w / wd) ** 2) + 0.35 * rag + np.where(away > 0.05, 9, 0)
        f = np.minimum(f, (r - 1) * wd)
    m = float(t.get("moth", 0))
    if m:
        f = np.minimum(f, (1 - m * 0.30 - ct.cloud(p, 0.028, seed + 9, 2) + 0.35 * step(0.6, 0.4, ct.cloud(p, 0.22, seed + 12, 2))) * 0.03)
    return f


def slits(v, n, t):
    """The tears of a garment, on places of its surface: count, [min, max] half length, share of width."""
    rng = np.random.default_rng(int(t.get("seed", 1)) * 13 + 5)
    out = []
    lo = float(t.get("from_y", -1))
    ok = np.flatnonzero((v[:, 1] > lo) & (v[:, 1] < float(t.get("to_y", 9))) & (np.linalg.norm(n, axis=1) > 0.5))
    for i in range(int(t.get("slits", 0))):
        c = ok[rng.integers(len(ok))]
        a = np.cross(n[c], rng.normal(size=3))
        a = a / np.linalg.norm(a)
        ln = rng.uniform(*t.get("long_m", [0.03, 0.09]))
        out.append((v[c], a, n[c], ln, ln * rng.uniform(*t.get("wide", [0.14, 0.45]))))
    return out


# --- wounds ---------------------------------------------------------------------------------------------------------

def wounds(p, n, marks, k):
    """marks: [{at (3), r, kind bite | gash | ribs | cheek | burst, seed}]. Returns open 0..1 (skin gone), rim 0..1 (its torn edge),
    bone 0..1, deep m, bruise 0..1 around it."""
    z = np.zeros(len(p), np.float32)
    open_, rim, bone, deep, sore = z.copy(), z.copy(), z.copy(), z.copy(), z.copy()
    for m in marks:
        s = int(m.get("seed", 3))
        at, r = np.array(m["at"], np.float32), float(m["r"])
        near = np.linalg.norm(p - at, axis=1) < r * 3.2
        if not near.any():
            continue
        q, d = p[near], (p[near] - at)
        st = np.array(m.get("stretch", [1, 1, 1]), np.float32)
        dist = np.linalg.norm(d / st, axis=1) / r
        edge = (ct.cloud(q, r * 0.55, s, 4) - 0.5) * 0.75 + (ct.cloud(q, 0.004, s + 5, 2) - 0.5) * 0.22
        if m["kind"] == "bite":   # the arch of the teeth in the edge
            ang = np.arctan2(d[:, 1], d[:, 0] + d[:, 2])
            edge = edge + 0.12 * np.abs(np.sin(ang * 7))
        x = 1 - dist + edge
        o = step(0.0, 0.10, x)
        open_[near] = np.maximum(open_[near], o)
        rim[near] = np.maximum(rim[near], np.exp(-((x - 0.02) / 0.09) ** 2))
        sore[near] = np.maximum(sore[near], np.exp(-np.maximum(-x, 0) * 2.4))
        dp = step(0, 0.55, x) * float(m.get("deep_m", r * 0.22))
        b = np.zeros(len(q), np.float32)
        if m["kind"] == "ribs":
            ax = np.abs(q[:, 0])
            ph = (q[:, 1] / k + 0.36 * ax / k + 0.10 * np.maximum(-q[:, 2], 0)) / 0.034
            rib = 0.5 + 0.5 * np.cos(2 * np.pi * ph)
            b = step(0.42, 0.66, rib + 0.12 * (ct.cloud(q, 0.012, s + 8, 2) - 0.5)) * step(0.12, 0.35, x)
            dp = dp * (1 - 0.8 * b)
        elif m["kind"] == "cheek":   # the side teeth
            b = step(0.10, 0.45, 0.5 + 0.5 * np.cos(2 * np.pi * (q[:, 2] + 0.35 * np.abs(q[:, 0])) / 0.0072)) * step(0.15, 0.4, x)
            gap = np.abs(q[:, 1] - at[1])
            b = b * step(0.0010, 0.0026, gap) * step(0.0125, 0.0105, gap)
        elif m.get("bone"):
            b = step(0.45, 0.7, x + 0.3 * (ct.cloud(q, 0.02, s + 8, 2) - 0.5))
        bone[near] = np.maximum(bone[near], b)
        deep[near] = np.maximum(deep[near], dp)
    return open_, rim, bone, deep, sore


# --- skin -----------------------------------------------------------------------------------------------------------

def skin(c, p, n, s, f):
    """c: linear colour of the living skin. s: the person's "dead" numbers; f: {k size, eyes, mouth, nose, hand, finger, foot, head, scalp, down (0..1: hangs or
    stands lowest, blood pools there), open... from wounds}. Returns (colour, relief m, skin share 0..1)."""
    k, sd = f["k"], int(s.get("seed", 1))
    lum = c @ LUM
    c = c * (SKIN * float(s.get("lum", 1.0)) / np.median(lum))
    c = SKIN * (np.maximum(c, 1e-4) / SKIN) ** float(s.get("contrast", 0.85))
    c = mix((c @ LUM)[:, None], c, np.full(len(c), 0.8 * float(s.get("sat", 0.34)), np.float32))
    c = c * np.array(s.get("pallor", [0.98, 1.0, 0.86]), np.float32)
    big, mid, small = ct.cloud(p, 0.22 * k, sd), ct.cloud(p, 0.07 * k, sd + 7), ct.cloud(p, 0.012, sd + 13, 3)
    relief = (small - 0.5) * 0.0007
    c = c * (0.86 + 0.28 * small)[:, None]
    c = mix(c, c * col(0.70, 0.79, 0.58), step(0.40, 0.90, big) * float(s.get("green", 0.7)))
    c = mix(c, c * col(1.06, 1.02, 0.80), step(0.45, 0.9, ct.cloud(p, 0.15 * k, sd + 21)) * 0.7)
    c = mix(c, c * col(0.64, 0.55, 0.62), step(0.42, 0.88, mid * 0.6 + big * 0.4) * float(s.get("bruise", 0.75)))
    # livor: blood sank into the hands and lower legs, with a pale cloudy upper limit
    liv = np.clip(f["down"] * 1.5 + (mid - 0.5) * 0.9 - 0.25, 0, 1) * float(s.get("livid", 0.85))
    c = mix(c, c * col(0.62, 0.42, 0.47), liv)
    # marbling: the net of veins turned green-brown
    v1 = step(0.935, 0.995, ridges(p, 0.085 * k, sd + 31, 0.05)) * step(0.35, 0.62, ct.cloud(p, 0.17 * k, sd + 33, 2))
    v2 = step(0.93, 0.995, ridges(p, 0.034 * k, sd + 35, 0.022)) * step(0.45, 0.68, ct.cloud(p, 0.11 * k, sd + 37, 2))
    veins = np.maximum(v1, 0.7 * v2) * float(s.get("veins", 0.8))
    c = mix(c, c * col(0.42, 0.44, 0.46), veins)
    relief += 0.0005 * veins
    # dried out: lips, nose tip, finger ends go to brown leather, the skin cracks
    dry = np.maximum.reduce([f["lips"], f["nosetip"] * 0.3, f["finger"] * 0.9, f["toe"]])
    dry = np.clip(dry * (0.75 + 0.6 * mid), 0, 1)
    c = mix(c, c * col(0.42, 0.33, 0.30), dry)
    crack = step(0.93, 0.99, ridges(p, 0.013, sd + 41, 0.006)) * np.clip(0.25 + dry + step(0.6, 0.8, mid) * 0.5, 0, 1)
    c = mix(c, c * col(0.5, 0.38, 0.34), crack * 0.7)
    relief -= 0.0005 * crack
    # slipped skin: the top layer gone in patches, raw and dry under it
    slip = step(0.62, 0.86, ct.cloud(p, 0.10 * k, sd + 45, 4)) * float(s.get("slip", 0.7)) * (1 - f["head"] * 0.75)
    raw = mix(np.tile(col(0.115, 0.050, 0.034), (len(p), 1)), np.tile(col(0.18, 0.105, 0.064), (len(p), 1)), small)
    c = mix(c, raw, slip * 0.7)
    relief -= 0.0006 * slip
    # sockets, hollow temples and cheeks
    d = np.min([np.linalg.norm((p - e) / k * [1, 1.2, 0.8], axis=1) for e in f["eyes"]], axis=0)
    c = mix(c, c * col(0.24, 0.155, 0.17), step(0.040, 0.012, d) * 0.95)
    c = mix(c, c * col(0.62, 0.30, 0.28), np.exp(-((d - 0.0165) / 0.004) ** 2) * 0.75)   # sore lids
    c = c * (1 - 0.9 * f["inside"])[:, None]
    c = mix(c, c * col(0.58, 0.50, 0.50), f["hollow"] * 0.7)
    # ribs, breastbone and shoulder blades press through on the starved
    st = float(s.get("starved", 0))
    if st:
        ax = np.abs(p[:, 0])
        ph = (p[:, 1] / k + 0.36 * ax / k + 0.10 * np.maximum(-p[:, 2], 0)) / 0.034
        rib = 0.5 + 0.5 * np.cos(2 * np.pi * ph)
        rib = rib * f["chest"] * step(0.012, 0.035, ax)
        relief += 0.0038 * st * rib
        c = mix(c, c * col(0.70, 0.62, 0.60), (1 - rib) * f["chest"] * 0.55 * st)
    if s.get("stretched"):   # the swollen: tight belly, dark branching vessels, splits
        b = f["belly"] * float(s["stretched"])
        v = step(0.86, 0.985, ridges(p, 0.12 * k, sd + 61, 0.09)) * 0.95
        v = np.maximum(v, 0.7 * step(0.88, 0.99, ridges(p, 0.05 * k, sd + 63, 0.03)))
        c = mix(c, c * col(1.10, 1.05, 0.80), b * 0.6)
        c = mix(c, c * col(0.30, 0.27, 0.33), v * b)
        mark = step(0.90, 0.98, ridges(p * [1, 0.35, 1], 0.022, sd + 65, 0.01)) * step(0.5, 0.62, ct.cloud(p, 0.13, sd + 66, 2))
        c = mix(c, col(0.20, 0.085, 0.075) * np.ones((len(p), 1)), mark * b * 0.65)
        relief += 0.0008 * v * b - 0.0008 * mark * b
    # what is left of the hair on the scalp
    if f["scalp"].any():
        h = f["scalp"] * float(s.get("scalp", 0.95)) * step(0.10, 0.45, ct.cloud(p, 0.035, sd + 71, 3)) * (0.7 + 0.5 * small)
        c = mix(c, np.array(s.get("hair_color", [0.05, 0.042, 0.034]), np.float32) * np.ones((len(p), 1)), np.clip(h, 0, 0.8))
    # dirt ground in
    g = np.clip(step(0.55, 0.85, ct.cloud(p, 0.05, sd + 81)) * 0.6 + f["finger"] * 0.4, 0, 1) * float(s.get("dirt", 0.8))
    c = mix(c, col(0.050, 0.038, 0.027) * np.ones((len(p), 1)), g * 0.55)
    face = (f["head"] > 0.6) & (f["inside"] < 0.3) & (f["scalp"] < 0.3)   # as bright as the model needs, whatever was painted over it
    c = c * (SKIN * 0.84 * float(s.get("lum", 1.0)) / max(np.median((c @ LUM)[face]), 0.01))
    # open wounds
    o, rim, bone, sore = f["open"], f["rim"], f["bone"], f["sore"]
    c = mix(c, c * col(0.50, 0.28, 0.30), sore * 0.8)
    meat = ct.cloud(p * [1, 0.5, 1], 0.010, sd + 91, 3)
    flesh = mix(np.tile(col(0.020, 0.008, 0.006), (len(p), 1)), np.tile(col(0.105, 0.032, 0.022), (len(p), 1)), step(0.3, 0.8, meat))
    fat = np.tile(col(0.22, 0.15, 0.075), (len(p), 1))
    c = mix(c, flesh, o)
    c = mix(c, fat, rim * o * step(0.55, 0.75, ct.cloud(p, 0.009, sd + 93, 2)) * 0.6)
    c = mix(c, col(0.060, 0.022, 0.016) * np.ones((len(p), 1)), rim * (1 - o) * 0.75)
    bony = mix(np.tile(col(0.15, 0.105, 0.062), (len(p), 1)), np.tile(col(0.34, 0.28, 0.185), (len(p), 1)), small)
    c = mix(c, bony, bone * o)
    relief += o * (-0.0015 + 0.0016 * (meat - 0.5)) * (1 - bone) + rim * 0.0009 + bone * o * 0.0022
    return c, relief, (1 - o) * (1 - 0.6 * slip)


# --- cloth ----------------------------------------------------------------------------------------------------------

def cloth(c, p, n, d, field, base_y):
    """c: linear colour of the dyed, worn cloth (cast_textures.garment). d: the cloth's "dye"; field: tear_field."""
    sd = int(d.get("seed", 1)) + 300
    lum = c @ LUM
    c = c * (CLOTH * float(d.get("dead_lum", 1.0)) / max(np.median(lum), 1e-3))
    c = mix((c @ LUM)[:, None], c, np.full(len(c), float(d.get("sat", 0.7)), np.float32))
    big, mid, fine = ct.cloud(p, 0.3, sd), ct.cloud(p, 0.08, sd + 3), ct.cloud(p, 0.010, sd + 5, 3)
    sun = np.clip(n[:, 1], 0, 1) * step(0.9, 1.35, p[:, 1]) + 0.35 * big
    c = mix(c, (c @ LUM)[:, None] * col(1.22, 1.14, 0.98) + 0.006, np.clip(sun, 0, 1) * 0.55)
    # soaked and dried: brown clouds with a darker tide line
    for q, size, amount in ((sd + 11, 0.26, 0.55), (sd + 17, 0.15, 0.45)):
        x = ct.cloud(p, size, q, 4)
        k = step(0.44, 0.74, x) * amount * float(d.get("soaked", 0.8))
        c = mix(c, c * col(0.72, 0.60, 0.44), k)
        c = mix(c, c * col(0.45, 0.33, 0.22), np.exp(-((x - 0.62) / 0.02) ** 2) * amount * 0.4 * float(d.get("soaked", 0.8)))
    mud = np.clip(step(0.62, 0.02, p[:, 1] - base_y + (mid - 0.5) * 0.4), 0, 1) * (0.35 + 0.9 * mid)
    c = mix(c, col(0.085, 0.066, 0.046) * (0.6 + 0.8 * fine[:, None]), np.clip(mud, 0, 0.8) * float(d.get("mud", 0.75)))
    c = mix(c, col(0.030, 0.024, 0.018) * np.ones((len(p), 1)), step(0.62, 0.82, mid * 0.55 + fine * 0.45) * 0.55)
    c = c * (CLOTH * 1.15 * float(d.get("dead_lum", 1.0)) / max(np.median(c @ LUM), 1e-3))
    # frayed, darkened edge of a tear
    c = mix(c, c * 0.45, step(0.016, 0.0, field) * 0.8)
    c = mix(c, c * 1.5 + 0.01, step(0.004, 0.0, field) * step(0.4, 0.7, fine) * 0.6)
    relief = (fine - 0.5) * 0.0006 + (mid - 0.5) * 0.004 + 0.0012 * np.exp(-((field - 0.004) / 0.004) ** 2)
    thread = step(0.80, 0.93, ridges(p * [1, 0.2, 1], 0.010, sd + 31))   # threads left across the hole
    alive = (field > 0) | ((field > -0.012) & (thread > 0.5))
    return c, relief, alive


def dust(p, n, k, seed):
    y, side = p[:, 1] / k, np.abs(p[:, 0]) / k
    d = 0.95 * step(0.62, 0.04, y + (ct.cloud(p / k, 0.17, seed + 95, 3) - 0.5) * 0.35) \
        + 0.55 * step(0.2, 0.9, n[:, 1]) * step(0.95, 1.2, y) * step(0.34, 0.2, side)
    return np.clip(0.72 * d * (0.45 + 1.1 * ct.cloud(p / k, 0.045, seed + 96, 3)), 0, 1)


def blood(p, n, f, s, seed, field):
    """(fed, wound) heights 0..1: the shader shows what lies above a per-zombie threshold."""
    k = f["k"]
    r = (p - f["mouth"]) / k
    dn = -r[:, 1]
    front = step(-0.15, 0.35, n[:, 2]) * step(-0.22, -0.02, r[:, 2])
    grit = 0.62 + 0.55 * ct.cloud(p, 0.012, seed + 3) + 0.25 * (ct.cloud(p, 0.0035, seed + 5, 2) - 0.5)   # dried blood flakes off
    muzzle = np.exp(-((r[:, 0] / 0.036) ** 2 + (np.where(dn > 0, dn / 0.052, dn / 0.022)) ** 2)) * 0.95
    line = ct.cloud(p * [1, 0.05, 0.01], 0.009, seed + 11, 2)
    length = 0.05 + 0.60 * ct.cloud(p * [1, 0.001, 0.001], 0.016, seed + 13, 2) ** 2
    env = np.exp(-(r[:, 0] / (0.026 + np.maximum(dn, 0) * 0.10)) ** 2)
    drips = env * step(0.45, 0.80, line) * step(1.0, 0.35, dn / length) * (dn > 0) * 0.95
    soak = np.exp(-((r[:, 0] / 0.085) ** 2 + ((dn - 0.27) / 0.12) ** 2)) * (0.35 + 0.65 * ct.cloud(p, 0.06, seed + 21))
    fed = np.maximum.reduce([muzzle, drips, soak * 0.85]) * front * grit
    smear = ct.cloud(p * [0.35, 1, 1] if f["sleeve"] else p, 0.028, seed + 31)   # wiped along the arm
    fed = np.maximum(fed, f["hand"] * (0.15 + 0.85 * smear) * grit)
    w = np.clip(f["sore"] ** 1.5 * 0.95, 0, 1) * grit
    for m in f["marks"]:   # it ran down from each wound
        at, rr = np.array(m["at"]), float(m["r"])
        d = p - at
        dn = -d[:, 1]
        side = np.sqrt(d[:, 0] ** 2 + d[:, 2] ** 2)
        ln = 0.06 + 0.42 * ct.cloud(p * [1, 0.001, 1], 0.022, seed + 52, 2) ** 2
        run = np.exp(-(side / (rr * 0.9)) ** 2) * step(0.40, 0.78, ct.cloud(p * [1, 0.05, 1], 0.010, seed + 51, 2)) * step(1.0, 0.25, dn / ln) * (dn > 0)
        w = np.maximum(w, run * 0.95 * grit)
    w = np.maximum(w, step(0.035, -0.005, field) * ct.cloud(p, 0.05, seed + 61) * f["bleeds"] * 0.8 * grit)
    stain = (ct.cloud(p, 0.13, seed + 71) - 0.70) * 1.8
    return np.clip(fed, 0, 1), np.clip(np.maximum(w, stain), 0, 1)
