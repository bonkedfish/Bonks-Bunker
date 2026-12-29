# cast_gear - hats, jewellery, badges, bags and hand-held things for the people of people.json (D-216), modelled here by
# numbers onto each person's own head and clothes. Every item: {"kind": ..., options}. make() returns one mesh for all of
# a person's gear: (v, triangles, uv in the gear picture, weights). Depends on: numpy, gear_kit, garment.
import numpy as np
from scipy.spatial import cKDTree

import garment as ga
from gear_kit import box, cell, disc, loft, merge, tube


def ring_at(f, o, an, r, y=0.0, k=1.0):
    p = np.stack([np.sin(an) * r * k, np.broadcast_to(y, an.shape), np.cos(an) * r * k], 1)
    return p @ f.T + o


def brim(f, o, an, r, w, mat, curl=0.0, droop=0.0, front=1.0, side=1.0, back=1.0, arc=None, thick=0.003):
    """A brim round the band: curl lifts the sides, droop lowers front and back. arc: only this far round the front (rad)."""
    a = (an + np.pi) % (2 * np.pi) - np.pi
    wide = w * np.where(np.cos(a) > 0, side + (front - side) * np.cos(a) ** 2, side + (back - side) * np.cos(a) ** 2)
    if arc:
        wide = wide * np.clip((arc - np.abs(a)) / 0.55, 0, 1) ** 0.5 + 0.001
    rings = []
    for t, y in [(t, thick) for t in np.linspace(0, 1, 6)] + [(1.012, thick * 0.5)] + [(t, 0.0) for t in np.linspace(1, 0, 6)]:
        h = curl * np.abs(np.sin(a)) ** 2 * t ** 1.8 - droop * np.cos(a) ** 2 * t ** 1.6
        if arc:
            h = -droop * t ** 1.5 * (0.35 + 0.65 * np.cos(a * 1.4) ** 2) - 0.10 * w * np.sin(a) ** 2 * t
        rings.append(ring_at(f, o, an, r - 0.001 + wide * t, h + y))
    return loft(rings, mat)


def dome(f, o, an, r, high, mat, p=2.3, rings=9, low=0.0, squash=None):
    """A cap over the skull: from the band up to `high`."""
    out = [ring_at(f, o, an, r, low)] if low else []
    for t in np.linspace(0, 1, rings):
        k = max((1 - t ** p) ** (1 / p), 0.004)
        out.append(ring_at(f, o, an, r, high * t, k))
    return loft(out, mat)


def crown_hat(f, o, an, r, high, taper, mat, band, crease=0.03, pinch=0.25, band_h=0.028):
    """The crown of a felt hat with a hat band, a crease along the top and two dents in front."""
    rings, mats = [], []
    def row(y, k):
        x, z = np.sin(an) * r * k, np.cos(an) * r * k
        d = pinch * np.clip(y / high, 0, 1) ** 1.5 * np.clip(np.cos(an), 0, 1) ** 1.5
        yy = np.full(len(an), y)
        return np.stack([x * (1 - d), yy, z], 1)
    for y, k in ((0, 1.0), (0.001, 1.018), (band_h, 1.012), (band_h + 0.001, 0.995)):
        rings.append(row(y, k))
    mats += [band] * 3
    for t in np.linspace(0.35, 1, 6):
        rings.append(row(high * t, 1 - (1 - taper) * t ** 1.3))
        mats.append(mat)
    for k in (0.95, 0.8, 0.55, 0.3, 0.02):
        q = row(high, taper * k)
        q[:, 1] += 0.006 * (1 - k) - crease * np.exp(-(q[:, 0] / 0.026) ** 2) * (1 - 0.35 * np.clip(-np.cos(an), 0, 1))
        rings.append(q)
        mats.append(mat)
    return loft([q @ f.T + o for q in rings], mats)


# --- hats -----------------------------------------------------------------------------------------------------------

def hat(e, g):
    s, m = e["style"], e.get("mat", "felt_brown")
    up, tilt = float(e.get("up", 0.052)), float(e.get("tilt", -0.12))
    f, o, an, r = g.head_ring(up, tilt, float(e.get("clear", 0.004)), hair=not e.get("over_hair", False))
    top = ((np.array([0, g.top, g.mid[2]]) - o) @ f)[1]
    b = e.get("band", "leather_brown")
    if s == "cowboy":
        return [brim(f, o, an, r, e.get("wide", 0.085), m, curl=e.get("curl", 0.062), droop=0.012, side=1.0, front=1.05),
                crown_hat(f, o, an, r, e.get("high", max(top + 0.028, 0.118)), 0.82, m, b)]
    if s == "wide":   # a flat, tired brim
        return [brim(f, o, an, r, e.get("wide", 0.11), m, curl=0.012, droop=0.030, front=1.0, side=0.95),
                crown_hat(f, o, an, r, e.get("high", max(top + 0.022, 0.105)), 0.86, m, b, crease=0.018, pinch=0.12)]
    if s in ("porkpie", "bowler", "boater"):
        w = {"porkpie": 0.034, "bowler": 0.042, "boater": 0.058}[s]
        curl = {"porkpie": 0.010, "bowler": 0.022, "boater": 0.0}[s]
        out = [brim(f, o, an, r, w, m, curl=curl, droop=0.004 if s != "boater" else 0.0)]
        if s == "bowler":
            out += [dome(f, o, an, r, top + 0.018, m, p=2.7), loft([ring_at(f, o, an, r, y, 1.012) for y in (0.003, 0.028)], b)]
        else:
            h = max(top + 0.012, 0.085)
            out += [loft([ring_at(f, o, an, r, y, k) for y, k in ((0.0, 1.0), (0.001, 1.015), (0.03, 1.013), (0.031, 1.0), (h - 0.004, 0.97), (h, 0.95), (h - 0.001, 0.8), (h - 0.012 * (s == "porkpie"), 0.72), (h - 0.012 * (s == "porkpie"), 0.02))], [b, b, b] + [m] * 6)]
        return out
    if s == "sun":   # a soft wide sun hat
        return [brim(f, o, an, r, e.get("wide", 0.105), m, curl=-0.015, droop=0.035), dome(f, o, an, r, top + 0.014, m, p=2.6),
                loft([ring_at(f, o, an, r, y, 1.012) for y in (0.002, 0.024)], b)]
    if s == "bucket":
        return [loft([ring_at(f, o, an, r + 0.045 * t, -0.045 * t) for t in np.linspace(0, 1, 5)], m), dome(f, o, an, r, top + 0.012, m, p=3.2)]
    if s in ("cap", "trucker"):
        h = top + (0.022 if s == "trucker" else 0.010)
        front = e.get("front", m)
        v, t, u = dome(f, o, an, r, h, m, p=2.7 if s == "trucker" else 2.3, rings=10)
        if front != m:   # the panel in front has a colour of its own
            a = np.arctan2(((v - o) @ f)[:, 0], ((v - o) @ f)[:, 2])
            on = (np.abs(a[t]) < 1.05).all(1) & (np.abs(((v - o) @ f)[t][:, :, 1]).max(1) < h * 0.93)
            k = np.arange(len(t))[on]
            u[k] = cell(front, np.where(np.arange(3)[None, :, None] == 0, 0.3, 0.7) * np.ones((len(k), 3, 2)))
        out = [(v, t, u), brim(f, o, an, r, 0.07, e.get("peak", m), arc=1.15, droop=0.018), disc(o + f[:, 1] * h, f[:, 1], 0.007, m, 0.004, 8, 0.002, up=[0, 0, 1])]
        if "badge" in e:
            y = h * 0.42
            i = 0
            p = ring_at(f, o, an, r, y, (1 - (y / h) ** 2.7) ** (1 / 2.7))[i]
            nn = f[:, 2] * 0.93 + f[:, 1] * 0.36
            out.append(disc(p + nn * 0.001, nn, 0.026, e["badge"], 0.0025, 18))
        if s == "cap" and e.get("back"):   # worn back to front
            pass
        return out
    if s == "flat":   # a flat cap: the top leans over the small peak
        h = top + 0.012
        v, t, u = dome(f, o, an, r, h, m, p=3.0, rings=10)
        q = (v - o) @ f
        k = np.clip(q[:, 1] / h, 0, 1)
        q[:, 2] += 0.030 * np.sin(np.pi * k ** 0.8) * (q[:, 2] > 0) + 0.018 * k
        q[:, 0] *= 1 + 0.10 * np.sin(np.pi * k ** 0.7)
        q[:, 1] -= 0.016 * k * np.clip(q[:, 2] / 0.1, 0, 1)
        return [(q @ f.T + o, t, u), brim(f, o, an, r, 0.042, m, arc=1.0, droop=0.012)]
    if s == "beanie":
        k = float(e.get("slouch", 0.022))
        v, t, u = dome(f, o, an, r, top + k, m, p=2.15, rings=10)
        return [(v, t, u), loft([ring_at(f, o, an, r, y, c) for y, c in ((-0.004, 1.0), (-0.006, 1.03), (0.0, 1.05), (0.03, 1.05), (0.036, 1.03), (0.036, 1.0))], e.get("cuff", m))]
    if s == "hard":
        h = top + 0.030
        out = [dome(f, o, an, r + 0.012, h, m, p=2.4, rings=11), brim(f, o, an, r + 0.012, 0.050, m, arc=1.35, droop=0.010),
               loft([ring_at(f, o, an, r + 0.012, y, c) for y, c in ((0.0, 1.0), (-0.002, 1.05), (0.004, 1.055), (0.008, 1.0))], m)]
        for x in (-0.026, 0.0, 0.026):   # ridges over the top
            pts = []
            for a in np.linspace(-1.2, 1.2, 13):
                rr = (r[0] + 0.012)
                y = h * max(1 - (abs(np.sin(a))) ** 2.4, 0) ** (1 / 2.4)
                pts.append(np.array([x, y * (1 - (abs(x) / 0.1) ** 2.4) + 0.001, rr * np.sin(a)]) @ f.T + o)
            out.append(tube(pts, 0.0055, m, 6, 0.8, up=f[:, 0]))
        if "badge" in e:
            p = np.array([0, h * 0.40, (r[0] + 0.012) * (1 - 0.40 ** 2.4) ** (1 / 2.4)]) @ f.T + o
            out.append(disc(p, f[:, 2] * 0.9 + f[:, 1] * 0.43, 0.024, e["badge"], 0.003, 4 if e.get("square") else 16))
        return out
    if s == "visor":   # a dealer's or a sunny day's visor: band and peak, no top
        return [loft([ring_at(f, o, an, r, y, c) for y, c in ((-0.002, 1.0), (-0.002, 1.02), (0.03, 1.02), (0.03, 1.0))], b),
                brim(f, o, an, r, e.get("wide", 0.085), m, arc=1.35, droop=0.022, thick=0.002)]
    if s == "crown":
        n = len(an)
        up_ = np.array([0.030 + 0.046 * (1 - abs(((i / n * 8) % 1) - 0.5) * 2) for i in range(n)])
        out = [loft([ring_at(f, o, an, r + d, y) for d, y in ((0.0, 0.0), (0.004, 0.0), (0.004, 0.014), (0.0055, 0.016), (0.0055, 0.022))] + [ring_at(f, o, an, r + 0.004 + 0.012 * up_ / 0.076, up_)] + [ring_at(f, o, an, r + 0.001 + 0.012 * up_ / 0.076, up_)] + [ring_at(f, o, an, r, 0.0)], m)]
        out.append(dome(f, o, an, r - 0.002, top + 0.03, "wine", p=2.2, rings=7))
        for i in range(8):
            a = (i + 0.5) / 8 * 2 * np.pi
            rr = np.interp(a, an, r, period=2 * np.pi)
            d = np.array([np.sin(a), 0, np.cos(a)])
            out.append(disc((d * (rr + 0.017) + [0, 0.076, 0]) @ f.T + o, f @ d, 0.0075, "pearl", 0.004, 10, 0.004))
            a = i / 8 * 2 * np.pi
            d = np.array([np.sin(a), 0, np.cos(a)])
            rr = np.interp(a, an, r, period=2 * np.pi)
            out.append(disc((d * (rr + 0.005) + [0, 0.014, 0]) @ f.T + o, f @ d, 0.009, ("ruby", "emerald")[i % 2], 0.004, 8, 0.003))
        return out
    if s == "cone":   # a traffic cone, worn with conviction
        h, y0 = 0.40, 0.012
        prof = [(0.0, 1.0, "white"), (0.10, 0.80, "orange"), (0.16, 0.69, "white"), (0.235, 0.545, "orange"), (0.285, 0.45, "white"), (0.30, 0.42, "orange"), (h, 0.20, "orange"), (h + 0.001, 0.15, "black"), (h - 0.03, 0.13, "black")]
        mats = ["orange", "orange", "white", "orange", "white", "orange", "orange", "black"]
        mats = ["orange", "orange", "white", "orange", "orange", "orange", "orange", "black"]
        mean = r.mean()
        rr = lambda t: r * (1 - t) + mean * t
        out = [loft([ring_at(f, o, an, rr(min(y / 0.15, 1)), y + y0, k) for y, k, _ in prof], mats)]
        w = r.max() + 0.045   # the square foot, corners rounded
        sq = lambda k: w * k / np.maximum(np.maximum(np.abs(np.sin(an)), np.abs(np.cos(an))), 0.76)
        out.append(loft([ring_at(f, o, an, q, y) for q, y in ((r * 0.99, 0.0), (sq(1.0), 0.0), (sq(1.01), 0.006), (sq(0.985), 0.016), (r * 1.0, 0.017))], "orange"))
        return out
    if s == "scarf":   # a kerchief tied over the head
        return [dome(f, o, an, r, top + 0.006, m, p=2.2, rings=9), tube([(np.array([0.0, 0.0, -r[len(r) // 2] - 0.004]) + q) @ f.T + o for q in ([0, 0.01, 0], [0.02, -0.015, -0.012], [0.03, -0.05, -0.012])], [0.012, 0.01, 0.012], m, 6, 0.4)]
    raise ValueError(s)


# --- face and head --------------------------------------------------------------------------------------------------

def specs(e, g):
    """Glasses frames round the eyes; "dark": sunglasses, "up": pushed up on the head."""
    import build_cast as bc
    v, t, uv = bc.glasses({"rx": e.get("rx", 0.024), "ry": e.get("ry", 0.02)}, g.body, g.body.base)
    lens = uv[:, 0, 1] > 0.25
    keep = np.ones(len(t), bool) if e.get("dark") or e.get("tint") else ~lens
    out = np.empty((len(t), 3, 2))
    out[~lens] = cell(e.get("mat", "black"), np.full((1, 2), 0.5))
    out[lens] = cell(e.get("tint", "glass"), np.full((1, 2), 0.5))
    if e.get("up"):
        c = g.mid + np.array([0, 0.0, 0.0])
        a = -float(e["up"])
        q = v - c
        k = 1.12
        v = np.stack([q[:, 0] * 1.02, (q[:, 1] * np.cos(a) - q[:, 2] * np.sin(a)) * k, (q[:, 1] * np.sin(a) + q[:, 2] * np.cos(a)) * k], 1) + c
    return [(v, t[keep], out[keep])]


def headphones(e, g):
    f, o, an, r = g.head_ring(0.0, 0.0, 0.0)
    m = e.get("mat", "black")
    x = np.interp(np.pi / 2, an, r) + 0.004
    top = g.top - o[1] + 0.012 if g.hair is None else max(g.hair[:, 1].max(), g.top) - o[1] + 0.004
    arc = [np.array([x * 1.06 * np.sin(a) * (1 if abs(np.cos(a)) < 0.9 else 1), top * max(np.cos(a), -0.1), -0.012]) + o for a in np.linspace(-1.62, 1.62, 21)]
    out = [tube(arc, 0.0085, m, 8, 0.45, up=[0, 0, 1])]
    for s in (1, -1):
        c = o + np.array([s * (x - 0.002), -0.008, -0.012])
        out += [disc(c, [s, 0, 0], 0.041, "leather_black", 0.016, 20, 0.0), disc(c + [s * 0.016, 0, 0], [s, 0, 0], 0.036, m, 0.018, 20, 0.004), disc(c + [s * 0.034, 0, 0], [s, 0, 0], 0.02, e.get("ring", "silver"), 0.003, 16)]
    return out


def earpiece(e, g):
    j = g.mid + np.array([-(np.abs(g.skull[(np.abs(g.skull[:, 1] - g.eye[1] + 0.015) < 0.02)][:, 0]).max() - 0.006), -0.022, -0.008])
    n = g.body.joint["neck_01"]
    pts = [j + [0.0, 0, 0.012], j + [-0.006, 0.012, -0.006], j + [-0.002, 0.004, -0.028], j + [0.012, -0.03, -0.034], j + [0.022, -0.07, -0.04]]
    zig = []
    for a in np.linspace(0, len(pts) - 1, 46):
        i = min(int(a), len(pts) - 2)
        q = np.array(pts[i]) * (1 - a + i) + np.array(pts[i + 1]) * (a - i)
        zig.append(q + (0.0022 * np.array([np.cos(a * 34), 0, np.sin(a * 34)]) if a > 2 else 0))
    return [disc(j + [-0.002, 0, 0.012], [-1, 0, 0.3], 0.007, "black", 0.005, 10, 0.002), tube(zig, 0.0013, "pearl", 4)]


def cigar(e, g):
    from cast_textures import step  # noqa: F401
    front = g.skull[(np.abs(g.skull[:, 0]) < 0.01) & (np.abs(g.skull[:, 1] - g.eye[1] + 0.068) < 0.006)]
    p = np.array([0.012, g.eye[1] - 0.068, front[:, 2].max() - 0.004])
    d = np.array([0.35, -0.12, 0.93])
    d /= np.linalg.norm(d)
    out = [tube([p, p + d * 0.05, p + d * 0.085], 0.0062, e.get("mat", "leather_brown"), 8), tube([p + d * 0.085, p + d * 0.094], 0.0058, "felt_grey", 8)]
    return out


# --- neck and chest -------------------------------------------------------------------------------------------------

def bow(e, g):
    n = g.body.joint["neck_01"]
    p, nn = g.front(0, n[1] + float(e.get("up", 0.004)), 0.014)
    m, w, h = e.get("mat", "black"), float(e.get("wide", 0.058)), float(e.get("high", 0.021))
    out = []
    for s in (1, -1):
        rows = []
        for t in np.linspace(0, 1, 6):
            hh = h * (0.32 + 0.68 * np.sin(t * 1.9) / 0.95)
            x = s * w * t
            z = -0.010 * t ** 2 * 1.4
            an = np.linspace(0, 2 * np.pi, 10, endpoint=False)
            rows.append(np.stack([np.full(10, x), hh * np.cos(an), z + 0.0055 * np.sin(an) * (1 + 0.3 * np.cos(an * 3))], 1) + p)
        rows.append(np.tile(rows[-1].mean(0), (10, 1)))
        out.append(loft(rows, m, every=(3, 2)))
    out.append(box(p + [0, 0, 0.003], [0.017, 0.022, 0.014], m, round_=0.003))
    return out


def loop(e, g):
    """A chain, beads, a cord or strap round the neck; "hang": what is at its lowest point."""
    low, m = float(e.get("low", 0.12)), e.get("mat", "gold")
    pts, ups = g.neck_loop(low, float(e.get("wide", 0.07)), float(e.get("out", 0.004)), at=float(e.get("at", 0.0)))
    out = []
    if e.get("beads"):
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        r = float(e["beads"])
        for s in np.arange(0, d[-1], r * 2.05):
            c = np.array([np.interp(s, d, pts[:, k]) for k in range(3)])
            if c[2] < g.body.joint["neck_01"][2] - 0.01:
                continue
            rows = [c + r * np.stack([np.sin(b) * np.sin(np.linspace(0, 2 * np.pi, 6, endpoint=False)), np.full(6, np.cos(b)), np.sin(b) * np.cos(np.linspace(0, 2 * np.pi, 6, endpoint=False))], 1) for b in np.linspace(0.05, np.pi - 0.05, 5)]
            out.append(loft(rows, m))
    else:
        out.append(tube(pts, float(e.get("r", 0.0028)), m, 6, float(e.get("flat", 1.0)), up=ups))
    h = e.get("hang")
    if h:
        n = g.body.joint["neck_01"]
        y = n[1] + float(e.get("at", 0.0)) - low
        p, nn = g.front(0, y - 0.02, 0.006)
        if h == "medal":
            out += [disc(p - [0, 0.018, 0], nn, 0.034, e.get("hang_mat", "gold"), 0.004, 24, 0.002), disc(p - [0, 0.018, 0] + nn * 0.004, nn, 0.018, "ruby", 0.002, 5, 0, star=5)]
        elif h == "card":
            p, nn = g.front(0, y - 0.045, 0.006)
            fr = frame(nn)
            out += [box(p, [0.062, 0.088, 0.0025], "white", fr), box(p + fr[:, 2] * 0.0015 - fr[:, 1] * 0.012, [0.052, 0.05, 0.001], "print", fr), box(p + fr[:, 2] * 0.0015 + fr[:, 1] * 0.028, [0.052, 0.016, 0.001], e.get("hang_mat", "blue"), fr)]
        elif h == "cap":   # a bottle cap / coin
            out += [disc(p - [0, 0.004, 0], nn, 0.015, e.get("hang_mat", "gold"), 0.004, 14, 0.002)]
        elif h == "goat":   # D-217 a small goat's head: horns, ears, beard
            out += goat_head(p - [0, float(e.get("hang_down", 0.012)), 0], nn, float(e.get("hang_size", 0.021)), e.get("hang_mat", "gold"))
        elif h == "bolo":
            q, n2 = g.front(0, n[1] + 0.012, 0.006)
            out += [disc(q, n2, 0.017, "silver", 0.004, 16, 0.002), disc(q + n2 * 0.004, n2, 0.010, "teal", 0.003, 12, 0.002)]
        elif h == "camera":
            p, nn = g.front(0, y - 0.03, 0.03)
            fr = frame(nn)
            out += [box(p, [0.125, 0.078, 0.045], "black", fr, 0.006), box(p + fr[:, 1] * 0.043, [0.05, 0.02, 0.035], "steel", fr, 0.004), disc(p + fr[:, 2] * 0.022, nn, 0.030, "steel", 0.028, 20), disc(p + fr[:, 2] * 0.0505, nn, 0.025, "glass", 0.001, 20, 0.003), disc(p + fr[:, 1] * 0.038 + fr[:, 0] * 0.045, fr[:, 1], 0.008, "red", 0.005, 10, up=fr[:, 2])]
        elif h == "goggles":
            for s in (1, -1):
                q, n2 = g.front(s * 0.034, n[1] - low + 0.012, 0.012)
                out += [disc(q, n2, 0.030, "leather_brown", 0.016, 20), disc(q + n2 * 0.016, n2, 0.027, "steel", 0.004, 20), disc(q + n2 * 0.0205, n2, 0.022, "glass", 0.001, 20, 0.003)]
    return out


def goat_head(c, n, r, m):
    """A flat cast pendant r high from the middle to the beard, facing n."""
    f = frame(n)
    at = lambda x, y, z=0.0: c + f @ (np.array([x, y, z]) * r)
    face = [(0.0, 0.62), (0.26, 0.50), (0.32, 0.18), (0.20, -0.30), (0.13, -0.55), (0.0, -0.62), (-0.13, -0.55), (-0.20, -0.30), (-0.32, 0.18), (-0.26, 0.50)]
    out = [loft([np.array([at(x * k, y * k, z) for x, y in face]) for k, z in ((0.9, 0.0), (1.0, 0.06), (0.95, 0.24), (0.55, 0.36), (0.03, 0.40))], m)]
    for s in (1, -1):
        horn = [at(s * x, y, z) for x, y, z in ((0.15, 0.50, 0.12), (0.34, 0.92, 0.10), (0.68, 1.06, 0.10), (0.98, 0.82, 0.12), (0.98, 0.42, 0.16), (0.74, 0.24, 0.20), (0.60, 0.40, 0.22))]
        out.append(tube(horn, np.array([0.17, 0.17, 0.16, 0.14, 0.12, 0.09, 0.04]) * r, m, 6, 0.8, up=n))
        out.append(tube([at(s * 0.26, 0.30, 0.12), at(s * 0.52, 0.12, 0.13), at(s * 0.78, -0.08, 0.10)], np.array([0.06, 0.12, 0.03]) * r, m, 5, 0.5, up=n))
        out.append(disc(at(s * 0.15, 0.22, 0.27), n, 0.055 * r, "black", 0.05 * r, 6))
    out.append(tube([at(0, -0.50, 0.12), at(0.02, -0.80, 0.12), at(0, -1.10, 0.10)], np.array([0.12, 0.10, 0.02]) * r, m, 6, 0.7, up=n))
    out.append(tube([at(-0.10, 0.60, 0.08), at(-0.07, 0.86, 0.08), at(0, 0.95, 0.08), at(0.07, 0.86, 0.08), at(0.10, 0.60, 0.08)], 0.045 * r, m, 5, up=n))
    return out


def frame(n, up=(0, 1, 0)):
    n = np.asarray(n, float) / np.linalg.norm(n)
    a = np.cross(up, n)
    a /= np.linalg.norm(a) + 1e-9
    return np.stack([a, np.cross(n, a), n], 1)


def badge(e, g):
    """Something pinned on the chest: star, round pin, name card, pocket square, pens."""
    n = g.body.joint["neck_01"]
    out = []
    for k, q in enumerate(e.get("at", [[0.085, -0.13]])):
        p, nn = g.front(q[0], n[1] + q[1], 0.003)
        m = e["mats"][k % len(e["mats"])] if "mats" in e else e.get("mat", "gold")
        s = e.get("shape", "round")
        if s == "star":
            out += [disc(p, nn, float(e.get("r", 0.036)), m, 0.004, star=5, dome=0.004), disc(p + nn * 0.006, nn, 0.011, m, 0.003, 14, 0.001)]
            out += [disc(p + frame(nn) @ np.array([np.cos(a), np.sin(a), 0]) * float(e.get("r", 0.036)) * 0.99, nn, 0.005, m, 0.005, 8, 0.001) for a in np.pi / 2 + np.arange(5) * 2 * np.pi / 5]
        elif s == "card":
            fr = frame(nn)
            out += [box(p + nn * 0.005, [0.062, 0.02, 0.006], m, fr), box(p + nn * 0.0082, [0.052, 0.012, 0.001], "print", fr)]
        elif s == "square":   # a folded handkerchief in the breast pocket
            fr = frame(nn)
            for x, h in ((-0.011, 0.024), (0.0, 0.032), (0.011, 0.026)):
                c = p + fr[:, 0] * x
                v = np.array([c - fr[:, 0] * 0.014, c + fr[:, 0] * 0.014, c + fr[:, 1] * h + nn * 0.004, c + nn * 0.006])
                out.append((v, np.array([[0, 1, 3], [1, 2, 3], [2, 0, 3]]), cell(m, np.array([[[0, 0], [1, 0], [0.5, 0.3]], [[1, 0], [0.5, 1], [0.5, 0.3]], [[0.5, 1], [0, 0], [0.5, 0.3]]], float))))
        elif s == "pens":
            fr = frame(nn)
            for x, c in ((-0.009, "blue"), (0.0, "red"), (0.009, "black")):
                out.append(tube([p + fr[:, 0] * x + fr[:, 1] * y + nn * 0.004 for y in (-0.01, 0.035, 0.04)], 0.0036, c, 6))
        else:
            out.append(disc(p, nn, float(e.get("r", 0.014)) * (1 + 0.35 * ((k * 7) % 3 - 1)), m, 0.003, 14, 0.003))
    return out


def belt(e, g):
    y = g.body.joint["pelvis"][1] + float(e.get("up", 0.03))
    h = float(e.get("high", 0.036))
    out = [loft([g.girdle(y + d, o) for d, o in ((-h / 2, 0.003), (-h / 2, 0.007), (h / 2, 0.007), (h / 2, 0.003))], e.get("mat", "leather_brown"))]
    p, nn = g.front(0, y, 0.006)
    if e.get("buckle"):
        fr = frame(nn)
        out += [box(p + nn * 0.004, [0.085, 0.056, 0.006], e["buckle"], fr, 0.002), disc(p + nn * 0.007, nn, 0.017, "silver" if e["buckle"] == "gold" else "gold", 0.003, star=5, sides=10)]
    if e.get("bag"):   # a belt bag in front
        q, n2 = g.front(float(e.get("bag_x", 0.02)), y - 0.012, 0.030)
        fr = frame(n2)
        out += [box(q, [0.20, 0.115, 0.062], e["bag"], fr, 0.018), box(q + fr[:, 2] * 0.031 - fr[:, 1] * 0.012, [0.15, 0.062, 0.012], e["bag"], fr, 0.005), box(q + fr[:, 2] * 0.030 + fr[:, 1] * 0.032, [0.17, 0.005, 0.005], "silver", fr)]
    if e.get("pouches"):
        for x in e["pouches"]:
            q, n2 = g.front(x, y - 0.045, 0.022)
            out += [box(q, [0.075, 0.095, 0.045], e.get("mat", "leather_brown"), frame(n2), 0.008), box(q + n2 * 0.022 + [0, 0.02, 0], [0.079, 0.05, 0.008], e.get("mat", "leather_brown"), frame(n2), 0.002)]
    return out


def bag(e, g):
    """A satchel at the hip with its strap across the chest."""
    s = float(e.get("side", 1))
    hip = g.body.joint["pelvis"][1]
    m = e.get("mat", "canvas")
    w = g.girdle(hip - 0.06, 0.012)
    i = int(np.argmin(np.abs(np.arctan2(w[:, 0] - w[:, 0].mean(), w[:, 2] - w[:, 2].mean()) - s * 2.0)))
    c = w[i] + np.array([s * 0.028, -0.07, -0.03])
    out = [box(c, [0.075, 0.24, 0.31], m, round_=0.016), box(c + [s * 0.040, 0.035, 0], [0.012, 0.15, 0.30], m, round_=0.004), box(c + [s * 0.047, -0.035, 0.0], [0.005, 0.03, 0.03], "silver")]
    n = g.body.joint["neck_01"]
    pts, ups = [], []
    for t in np.linspace(0, 1, 12):   # front: from the bag to the far shoulder
        p, nn = g.front(s * (0.15 * (1 - t) - 0.085 * t), hip + 0.04 + (n[1] + 0.012 - hip - 0.04) * t, 0.006, spread=0.03)
        pts.append(p); ups.append(nn)
    for t in np.linspace(0, 1, 12):   # back
        p, nn = g.front(s * (-0.09 * (1 - t) + 0.15 * t), n[1] + 0.01 - (n[1] - 0.03 - hip) * t, 0.006, sign=-1, spread=0.03)
        pts.append(p); ups.append(nn)
    pts, ups = np.array(pts), np.array(ups)
    for _ in range(3):
        pts[1:-1] = pts[1:-1] * 0.5 + (pts[:-2] + pts[2:]) * 0.25
    out.append(tube(pts + ups * 0.003, 0.017, e.get("strap", m), 6, 0.18, up=ups))
    return out


def pack(e, g):
    """A pack or bedroll on the back with two shoulder straps."""
    n, hip = g.body.joint["neck_01"], g.body.joint["pelvis"][1]
    m = e.get("mat", "canvas")
    y = (n[1] + hip) / 2 + 0.05
    p, nn = g.front(0, y, 0.0, sign=-1, spread=0.05)
    out = []
    if not e.get("only_roll"):
        out += [box(p + [0, 0, -0.075], [0.29, 0.36, 0.14], m, round_=0.025), box(p + [0, 0.05, -0.15], [0.24, 0.2, 0.025], m, round_=0.008), box(p + [0, -0.09, -0.155], [0.20, 0.11, 0.045], m, round_=0.012)]
        out += [box(p + [x, 0.0, -0.166], [0.018, 0.30, 0.006], "leather_brown") for x in (-0.07, 0.07)]
    if e.get("roll"):
        yy = y + (0.235 if not e.get("only_roll") else 0.02)
        c = np.array([0, yy, p[2] - 0.075])
        an = np.linspace(0, 2 * np.pi, 14, endpoint=False)
        ring = lambda x, r: c + np.stack([np.full(14, x), r * np.cos(an), r * np.sin(an)], 1)
        out.append(loft([ring(-0.225, 0.004), ring(-0.225, 0.052), ring(-0.215, 0.064)] + [ring(x, 0.066 + 0.003 * (i % 2)) for i, x in enumerate(np.linspace(-0.19, 0.19, 7))] + [ring(0.215, 0.064), ring(0.225, 0.052), ring(0.225, 0.004)], e["roll"]))
        out += [loft([ring(x, r) for x, r in ((a - 0.012, 0.066), (a - 0.012, 0.0725), (a + 0.012, 0.0725), (a + 0.012, 0.066))], "leather_brown") for a in (-0.12, 0.12)]
    for s in (1, -1):
        pts, ups = [], []
        for t in np.linspace(0, 1, 9):
            q, k = g.front(s * np.interp(t, [0, 0.4, 1], [0.15, 0.115, 0.085]), y - 0.14 + (n[1] + 0.02 - y + 0.14) * t, 0.006, spread=0.03)
            pts.append(q); ups.append(k)
        q, k = g.front(s * 0.085, n[1] - 0.02, 0.008, sign=-1)
        pts.append(q); ups.append(k)
        pts, ups = np.array(pts), np.array(ups)
        for _ in range(2):
            pts[1:-1] = pts[1:-1] * 0.5 + (pts[:-2] + pts[2:]) * 0.25
        out.append(tube(pts + ups * 0.003, 0.021, e.get("strap", "leather_brown"), 6, 0.2, up=ups))
    return out


def golf_bags(e, g):
    """D-227 a caddie's load: golf bags slung across the back, clubs sticking out over the shoulders, a rolled mat under them."""
    n, hip = g.body.joint["neck_01"], g.body.joint["pelvis"][1]
    y = (n[1] + hip) / 2 + 0.04
    p, nn = g.front(0, y, 0.0, sign=-1, spread=0.05)
    out = []
    an = np.linspace(0, 2 * np.pi, 14, endpoint=False)
    for k, (side, m) in enumerate(zip((1, -1, 1), e.get("mats", ["green", "leather_brown", "red"])[: int(e.get("n", 2))])):
        d = np.array([side * (0.42 if k < 2 else 0.05), 1.0, -0.04]); d /= np.linalg.norm(d)
        c = p + np.array([0, -0.02, -0.12 - 0.10 * k])
        a = np.cross(d, [0, 0, 1.0]); a /= np.linalg.norm(a); b = np.cross(d, a)
        ring = lambda t, r: c + d * t + (np.cos(an) * r)[:, None] * a + (np.sin(an) * r)[:, None] * b
        out.append(loft([ring(t, r) for t, r in ((-0.42, 0.004), (-0.42, 0.088), (-0.40, 0.098), (-0.10, 0.096), (0.18, 0.10), (0.34, 0.112), (0.37, 0.112), (0.37, 0.09), (0.32, 0.004))], m))
        out += [loft([ring(t, r) for t, r in ((a0 - 0.012, 0.098), (a0 - 0.012, 0.105), (a0 + 0.012, 0.105), (a0 + 0.012, 0.098))], "leather_black") for a0 in (-0.30, 0.05, 0.27)]
        rng = np.random.default_rng(11 + k)
        for i in range(7):
            t = i * 2.4
            q = c + d * 0.30 + (a * np.cos(t) + b * np.sin(t)) * 0.055
            e1 = q + d * (0.30 + 0.12 * rng.random()) + (a * np.cos(t) + b * np.sin(t)) * 0.03
            out.append(tube([q, e1], 0.0045, "silver", 5))
            if i % 3 == 0:
                out.append(box(e1 + a * 0.02, [0.085, 0.05, 0.07], "wine", round_=0.02))
            else:
                out.append(box(e1 + a * 0.022, [0.07, 0.045, 0.012], "steel"))
    q = p + np.array([0, -0.21, -0.12])
    ring = lambda x, r: q + np.stack([np.full(14, x), r * np.cos(an), r * np.sin(an)], 1)
    out.append(loft([ring(-0.23, 0.004), ring(-0.23, 0.066), ring(0.0, 0.07), ring(0.23, 0.066), ring(0.23, 0.004)], "canvas"))
    return out + [x for x in pack({**e, "only_roll": True, "roll": False}, g)]


def straps(e, g):
    """Braces / suspenders over a shirt."""
    n, hip = g.body.joint["neck_01"], g.body.joint["pelvis"][1] + float(e.get("up", 0.05))
    out = []
    for s in (1, -1):
        pts, ups = [], []
        for t in np.linspace(0, 1, 14):
            q, k = g.front(s * np.interp(t, [0, 0.5, 1], [0.085, 0.095, 0.078]), hip + (n[1] + 0.015 - hip) * t, 0.004, spread=0.026)
            pts.append(q); ups.append(k)
        for t in np.linspace(0, 1, 14):
            q, k = g.front(s * np.interp(t, [0, 0.55, 1], [0.085, 0.02, 0.06]), n[1] - 0.01 - (n[1] - 0.01 - hip) * t, 0.004, sign=-1, spread=0.026)
            pts.append(q); ups.append(k)
        pts, ups = np.array(pts), np.array(ups)
        for _ in range(2):
            pts[1:-1] = pts[1:-1] * 0.5 + (pts[:-2] + pts[2:]) * 0.25
        out.append(tube(pts + ups * 0.002, 0.0155, e.get("mat", "red"), 6, 0.16, up=ups))
        out.append(box(pts[1] + ups[1] * 0.005, [0.034, 0.028, 0.004], "gold", frame(ups[1])))
    return out


def kerchief(e, g):
    """A cloth tied round the neck: a rolled ring and a point hanging in front."""
    m = e.get("mat", "bandana")
    n = g.body.joint["neck_01"]
    pts, ups = g.neck_loop(float(e.get("low", 0.035)), 0.066, 0.010)
    out = [tube(pts, [0.013 + 0.003 * np.sin(i * 1.9) for i in range(len(pts))], m, 8, 0.75, up=ups)]
    deep, rows = float(e.get("deep", 0.135)), []
    for t in np.linspace(0, 1, 7):
        y = n[1] + 0.012 - deep * t
        w = 0.092 * (1 - t) ** 0.85 + 0.002
        row = []
        for x in np.linspace(-1, 1, 11):
            p, nn = g.front(x * w, y + 0.030 * abs(x) * (1 - t), 0.011 - 0.004 * t, spread=0.03)
            row.append(p + [0, 0, 0.0035 * np.sin(x * 9) * (1 - t)])
        rows.append(row)
    out.append(loft(rows, m, closed=False, every=(3, 2)))
    return out


def sash(e, g):
    """A winner's belt: a wide strap with a big plate."""
    y = g.body.joint["pelvis"][1] + float(e.get("up", 0.05))
    p, nn = g.front(0, y, 0.008)
    fr = frame(nn)
    out = [loft([g.girdle(y + d, o) for d, o in ((-0.045, 0.004), (-0.045, 0.009), (0.045, 0.009), (0.045, 0.004))], "leather_black"), disc(p + nn * 0.004, nn, 0.078, "gold", 0.006, 28, 0.004), disc(p + nn * 0.011, nn, 0.05, "ruby", 0.003, 24, 0.001), disc(p + nn * 0.015, nn, 0.042, "gold", 0.004, star=5, dome=0.004)]
    for s in (1, -1):
        q, n2 = g.front(s * 0.125, y, 0.010)
        out += [disc(q, n2, 0.034, "gold", 0.004, 20, 0.003), disc(q + n2 * 0.006, n2, 0.012, "ruby", 0.003, 10, 0.002)]
    return out


# --- in the hand (modelled in the idle pose, then carried back to the rest pose) -------------------------------------

def held(e, g):
    b, side = g.body, e.get("hand", "r")
    i = g.low.index("hand_" + side)
    xf = b.poses["idle"][i]
    sx = 1 if side == "l" else -1
    grip = [k for k, n in enumerate(g.low) if n in ("middle_01_" + side, "index_01_" + side, "ring_01_" + side)]
    c0 = np.mean([b.poses["idle"][k][:, :3] @ b.head[k] + b.poses["idle"][k][:, 3] for k in grip], 0)
    wrist = xf[:, :3] @ b.head[i] + xf[:, 3]
    palm = c0 + (c0 - wrist) / np.linalg.norm(c0 - wrist) * 0.02 + np.array([-sx * 0.022, 0, 0.004])
    k = e["what"]
    if k == "stick":   # a pool cue or a long handle standing on the ground beside the foot
        foot = np.array([palm[0] + sx * 0.05, 0.004, palm[2] + 0.06])
        d = (palm - foot) / np.linalg.norm(palm - foot)
        q = lambda t: foot + d * t
        if e.get("shovel"):
            blade = [(0.0, 0.004), (0.02, 0.05), (0.06, 0.085), (0.14, 0.098), (0.24, 0.098), (0.255, 0.04), (0.30, 0.021)]
            a, up = np.array([1.0, 0, 0]), np.array([0, 0, 1.0])
            an = np.linspace(0, 2 * np.pi, 12, endpoint=False)
            rows = [q(t) + a * (np.cos(an) * w)[:, None] + up * (0.006 * np.sin(an) - 0.022 * (np.cos(an) * w / 0.1) ** 2 * (t < 0.26))[:, None] for t, w in blade]
            out = [loft(rows, "steel"), tube([q(0.24), q(0.34)], 0.021, "steel", 10), tube([q(t) for t in (0.32, 0.7, 1.0, 1.22)], 0.016, "wood", 10)]
            out += [tube([q(1.22) - a * 0.045 * 0 + [0, 0, 0], q(1.27) + a * 0.05], 0.010, "wood", 8), tube([q(1.22), q(1.27) - a * 0.05], 0.010, "wood", 8), tube([q(1.27) - a * 0.062, q(1.27) + a * 0.062], 0.014, "wood", 8)]
        else:
            out = [tube([q(t) for t in (0.0, 0.03)], 0.0148, "black", 10), tube([q(t) for t in (0.03, 0.30)], 0.0145, "leather_black", 10), tube([q(0.30), q(0.32)], 0.0138, "pearl", 10),
                   tube([q(t) for t in (0.32, 0.72)], [0.0135, 0.0115], "leather_red", 10), tube([q(0.72), q(0.735)], 0.0118, "gold", 10), tube([q(t) for t in (0.735, 1.0, 1.40)], [0.0112, 0.0095, 0.0065], "wood", 10), tube([q(1.40), q(1.425)], 0.0066, "pearl", 10), tube([q(1.425), q(1.435)], 0.0066, "blue", 10)]
    elif k == "clipboard":
        fr = np.stack([[0, 0, 1.0], [0, 1.0, 0], [-sx * 1.0, 0, 0]], 1)
        c = palm + np.array([sx * 0.005, -0.02, 0.05])
        out = [box(c, [0.235, 0.32, 0.005], "wood", fr), box(c + [sx * -0.004, -0.01, 0], [0.215, 0.28, 0.003], "paper", fr), box(c + [sx * -0.006, -0.02, 0], [0.18, 0.22, 0.001], "print", fr), box(c + [-sx * 0.006, 0.145, 0], [0.10, 0.03, 0.012], "silver", fr, 0.003)]
    elif k == "mug":
        an = np.linspace(0, 2 * np.pi, 16, endpoint=False)
        c = palm + np.array([0, -0.035, 0.02])
        ring = lambda y, r: c + np.stack([np.sin(an) * r, np.full(16, y), np.cos(an) * r], 1)
        out = [loft([ring(0, 0.002), ring(0, 0.037), ring(0.004, 0.040), ring(0.045, 0.040), ring(0.088, 0.041), ring(0.088, 0.037), ring(0.070, 0.036), ring(0.070, 0.002)], ["blue"] * 4 + ["white", "blue", "leather_brown"])]
    elif k == "bottle":
        an = np.linspace(0, 2 * np.pi, 12, endpoint=False)
        c = palm + np.array([0, -0.10, 0.015])
        ring = lambda y, r: c + np.stack([np.sin(an) * r, np.full(12, y), np.cos(an) * r], 1)
        out = [loft([ring(0, 0.002), ring(0, 0.029), ring(0.004, 0.031), ring(0.03, 0.031), ring(0.031, 0.0315), ring(0.10, 0.0315), ring(0.101, 0.031), ring(0.13, 0.030), ring(0.165, 0.016), ring(0.215, 0.0125), ring(0.222, 0.0135), ring(0.23, 0.012), ring(0.23, 0.002)], ["glass"] * 3 + ["paper"] * 3 + ["leather_brown"] * 6)]
    elif k == "can":
        an = np.linspace(0, 2 * np.pi, 14, endpoint=False)
        c = palm + np.array([0, -0.055, 0.015])
        ring = lambda y, r: c + np.stack([np.sin(an) * r, np.full(14, y), np.cos(an) * r], 1)
        out = [loft([ring(0, 0.002), ring(0, 0.026), ring(0.008, 0.033), ring(0.112, 0.033), ring(0.122, 0.027), ring(0.120, 0.002)], ["silver", "silver", e.get("mat", "red"), "silver", "silver"], every=(3, 1))]
    elif k == "tray":
        an = np.linspace(0, 2 * np.pi, 24, endpoint=False)
        c = palm + np.array([-sx * 0.0, 0.02, 0.0])
        n = np.array([sx * 0.98, 0.0, 0.2])
        out = [disc(c + np.array([sx * 0.02, 0.12, 0.0]), n, 0.165, "silver", 0.004, 28), disc(c + np.array([sx * 0.025, 0.12, 0.0]), n, 0.14, "steel", 0.002, 28)]
    elif k == "cane":
        foot = np.array([palm[0] + sx * 0.03, 0.004, palm[2] + 0.04])
        d = (palm - foot) / np.linalg.norm(palm - foot)
        q = lambda t: foot + d * t
        h = np.linalg.norm(palm - foot)
        out = [tube([q(0), q(0.03)], 0.011, "black", 8), tube([q(0.03), q(h * 0.5), q(h - 0.01)], 0.0095, e.get("mat", "wood"), 8), tube([q(h - 0.01) - [0, 0, 0.05], q(h + 0.012), q(h - 0.004) + [0, 0, 0.065]], 0.012, e.get("top", "silver"), 8)]
    else:
        raise ValueError(k)
    inv = np.linalg.inv(xf[:, :3])
    lift = np.array([0, getattr(b, "lift", 0.0), 0])
    return [((v - xf[:, 3]) @ inv.T, t, u) for v, t, u in out]


KINDS = {"hat": (hat, "head"), "specs": (specs, "head"), "headphones": (headphones, "head"), "earpiece": (earpiece, "head"), "cigar": (cigar, "head"),
         "bow": (bow, "neck_01"), "loop": (loop, None), "badge": (badge, None), "belt": (belt, None), "bag": (bag, None), "pack": (pack, "spine_03"), "golf_bags": (golf_bags, "spine_03"),
         "straps": (straps, None), "kerchief": (kerchief, None), "sash": (sash, None), "held": (held, "hand")}


def make(items, g):
    """All gear of a person as one mesh."""
    vs, ts, us, ws, o = [], [], [], [], 0
    for e in items:
        fn, bone = KINDS[e["kind"]]
        v, t, u = merge(fn(e, g))
        w = np.zeros((len(v), len(g.low)))
        if bone == "hand":
            bone = "hand_" + e.get("hand", "r")
        if bone:
            w[:, g.low.index(bone)] = 1
        else:   # moves with the cloth under it
            ok = g.arm < 0.35
            d, i = cKDTree(g.v[ok]).query(v, k=6)
            k = 1 / (d + 0.004) ** 2
            w = (g.w[ok][i] * (k / k.sum(1, keepdims=True))[..., None]).sum(1)
            if e["kind"] == "badge" or e.get("hang") or e["kind"] in ("belt", "sash", "bag"):   # stiff things don't bend
                lab = ga.parts([list(q) for q in t], len(v))
                for p in range(lab.max() + 1):
                    if np.ptp(v[lab == p], axis=0).max() < 0.4:
                        w[lab == p] = w[lab == p].mean(0)
        vs.append(v)
        ts.append(t + o)
        us.append(u)
        ws.append(ga.limit_weights(w))
        o += len(v)
    return np.vstack(vs), np.vstack(ts), np.vstack(us), np.vstack(ws)
