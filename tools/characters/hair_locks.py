# hair_locks - D-219 short, straight, slightly messy hair with a side parting (Dorn): some six hundred flat locks laid over the skull in
# layers, each a card of strands that ends in single hairs; wisps along the hairline; under it a coat whose strands thin out towards the
# skin, so forehead, temples and nape fade instead of ending in an edge. Used by build_people.py for a "hair" style with "made": "locks"
# (numbers below, people.json "hair"). The picture (locks_picture) is grey: the game tints it.
# Depends on: numpy, scipy, Pillow, cast_textures (scalp_mask, step), garment, hair_curls (scatter).
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree

import cast_textures as ct
import garment as ga
from hair_curls import scatter

LANES = 6
RIBBONS = 0.75


def locks_picture(dst, n=1024):
    """Locks run from the top (root) to the bottom (tip). Right quarter: the undercoat, dense at the top, single short hairs at the bottom."""
    rng = np.random.default_rng(31)
    a, l = np.zeros((n, n), np.float32), np.zeros((n, n), np.float32)
    w = int(n * RIBBONS) // LANES
    y = np.arange(0, n, 10)
    for k in range(LANES):
        pic, cov = Image.new("L", (w * 2, n), 0), Image.new("L", (w * 2, n), 0)
        dp, dc = ImageDraw.Draw(pic), ImageDraw.Draw(cov)
        clump = rng.uniform(0.2, 0.8, 4)
        for i in rng.permutation(95):
            u = 0.06 + 0.88 * (i + rng.random()) / 95
            edge = abs(u - 0.5) * 2
            c = clump[np.argmin(abs(clump - u))]
            f = y / n
            x = (u + (c - u) * 0.55 * f ** 2 + 0.03 * np.sin(f * rng.uniform(2, 6) + rng.uniform(0, 6)) * f) * w * 2
            end = 1 - rng.random() ** 1.4 * 0.42 - 0.12 * edge
            start = rng.random() * 0.05 * (1 + edge)
            q = [(float(x[j]), float(y[j])) for j in range(len(y)) if start <= f[j] <= end]
            if len(q) < 2:
                continue
            tone = 70 + 175 * rng.random() ** 1.1
            dp.line(q, fill=int(tone), width=5)
            dc.line(q, fill=255, width=int(rng.choice([3, 4, 5])))
        p = np.asarray(pic.filter(ImageFilter.GaussianBlur(0.8)).resize((w, n), Image.LANCZOS)).astype(np.float32)
        c = np.asarray(cov.resize((w, n), Image.LANCZOS)).astype(np.float32)
        a[:, k * w:(k + 1) * w], l[:, k * w:(k + 1) * w] = c, p * np.interp(np.arange(n) / n, [0, 0.12, 0.6, 1], [0.72, 0.9, 1.0, 1.12])[:, None]
    x0 = LANES * w
    pic, cov = Image.new("L", (n - x0, n), 110), Image.new("L", (n - x0, n), 0)
    dp, dc = ImageDraw.Draw(pic), ImageDraw.Draw(cov)
    for _ in range(5200):   # v 1 = deep in the hair, v 0 = the last hairs on the skin
        x, f = rng.random() * (n - x0), rng.random() ** 1.7
        yy, g = f * n, rng.uniform(26, 70)
        t = 1.57 + rng.normal(0, 0.28)
        q = [x, yy, x + g * np.cos(t), min(yy + g * np.sin(t), n * 0.985)]
        dp.line(q, fill=int(rng.uniform(70, 190)), width=3)
        dc.line(q, fill=255, width=3 if f < 0.6 else 2)
    l[:, x0:] = np.asarray(pic.filter(ImageFilter.GaussianBlur(0.6)))
    a[:, x0:] = np.maximum(np.asarray(cov).astype(np.float32), 255.0 * (np.arange(n) < n * 0.42)[:, None])
    flat = np.where(a > 30, l, 120)
    Image.fromarray(np.clip(np.dstack([flat, flat, flat, a]), 0, 255).astype(np.uint8)).save(dst, quality=90, alpha_quality=95, method=4, exact=True)


def build(spec, body, plain_v, at):
    """(v, triangles, uv per corner, weights, normals), like hair_curls.build."""
    rng = np.random.default_rng(int(spec.get("seed", 9)))
    mask = ct.scalp_mask(plain_v, at) * (plain_v[:, 1] > at["neck"][1] + 0.02)
    skull = body.v[mask > 0.5]
    mid = np.array([0.0, np.percentile(skull[:, 1], 45), skull[:, 2].mean()])
    up = body.v[:, 1] > body.joint["neck_01"][1] - 0.02
    head_v, head_n = body.v[up], body.n[up]
    tree = cKDTree(head_v)
    keep = [f for f in body.faces if mask[f].max() > 0.05]
    t, _ = ga.triangles(keep)
    ids = np.unique(t)
    new = -np.ones(len(body.v), int)
    new[ids] = np.arange(len(ids))
    uv0 = np.stack([RIBBONS + 0.012 + 0.226 * np.abs(((np.arctan2(body.v[ids, 0], body.v[ids, 2] - mid[2]) / 6.284 + 0.5) * 8) % 2 - 1), np.clip(mask[ids], 0.015, 0.98)], 1)
    vs = [body.v[ids] + body.n[ids] * (0.0008 + float(spec.get("under_m", 0.0045)) * mask[ids])[:, None]]
    ts, us, ns, o = [new[t]], [uv0[new[t]]], [body.n[ids]], len(ids)
    a, b, c = (body.v[t[:, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    m = 14000
    i = rng.choice(len(t), m, p=area / area.sum())
    r1, r2 = np.sqrt(rng.random(m))[:, None], rng.random(m)[:, None]
    bary = np.hstack([1 - r1, r1 * (1 - r2), r1 * r2])
    root = (body.v[t[i]] * bary[..., None]).sum(1)
    out = (body.n[t[i]] * bary[..., None]).sum(1)
    pm = (mask[t[i]] * bary).sum(1)
    high = ct.step(0.03, 0.08, root[:, 1] - at["eye"][1])
    front = ct.step(0.0, 0.05, root[:, 2] - mid[2])
    gap = float(spec.get("gap_m", 0.0092))
    body_of = scatter(root, np.where(pm > 0.55, gap, 9), 3)
    body_of = body_of[pm[body_of] > 0.55]
    wisp = scatter(root, np.where((pm > 0.12) & (pm < 0.62), gap * 0.55, 9), 5)
    wisp = wisp[(pm[wisp] > 0.12) & (pm[wisp] < 0.62)]
    top, sides, wide, part = (float(spec.get(k, d)) for k, d in (("top_m", 0.085), ("side_m", 0.042), ("ribbon_m", 0.015), ("part_x", 0.027)))
    mess = float(spec.get("mess", 0.22))
    for j, (i, thin) in enumerate([(q, False) for q in body_of] + [(q, True) for q in wisp]):
        p0, nn = root[i], out[i] / np.linalg.norm(out[i])
        hi, fr = high[i], front[i] * high[i]
        ln = (sides + (top - sides) * hi) * rng.uniform(0.75, 1.15) * (0.42 if thin else 1.0)
        away = 1.0 if p0[0] > part else -1.0       # from the parting to both sides
        crown = 1.0 if p0[2] < mid[2] - 0.035 else 0.0
        flow = np.array([away * (1.0 - 0.6 * crown), -0.15 - 0.6 * crown, 0.30 * fr - 0.45]) * hi + np.array([0.0, -1.0, -0.42]) * (1 - hi)
        flow = flow / np.linalg.norm(flow) + rng.normal(0, mess, 3)
        lay = 0.0012 if thin else rng.uniform(0.003, 0.0125) * (0.45 + 0.55 * hi) + 0.006 * fr
        k = 4 if thin else 7
        line, d = [p0 + nn * (0.0006 if thin else 0.0015)], nn * (0.25 if thin else 0.75 + 0.5 * fr) + flow * 0.8
        for q in range(k):
            f = (q + 1) / k
            h = tree.query(line[-1])[1]
            want = flow - head_n[h] * (flow @ head_n[h]) * 0.9 + np.array([0, -0.55 * f, 0])
            d = d * 0.45 / np.linalg.norm(d) + 0.55 * want / np.linalg.norm(want)
            x = line[-1] + d / np.linalg.norm(d) * ln / k
            h = tree.query(x)[1]
            dep = (x - head_v[h]) @ head_n[h]
            low = 0.001 + lay * min(f * 2.6, 1.0)
            line.append(x + head_n[h] * ((low - dep) if dep < low else -0.35 * (dep - low)))
        line = np.array(line)
        line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
        tan = np.gradient(line, axis=0)
        tan /= np.linalg.norm(tan, axis=1, keepdims=True)
        hn = head_n[tree.query(line)[1]]
        e = np.cross(tan, hn)
        e /= np.linalg.norm(e, axis=1, keepdims=True)
        roll = rng.normal(0, 0.22)
        e = e * np.cos(roll) + hn * np.sin(roll)
        s = np.linspace(0, 1, k + 1)
        ww = (0.007 if thin else wide * rng.uniform(0.75, 1.25)) * np.interp(s, [0, 0.25, 1], [0.8, 1.0, 0.72])
        rows = np.empty((2 * (k + 1), 3))
        rows[0::2], rows[1::2] = line - e * ww[:, None] / 2, line + e * ww[:, None] / 2
        lane = rng.integers(LANES)
        u0, u1 = (lane + 0.02) * RIBBONS / LANES, (lane + 0.98) * RIBBONS / LANES
        if thin:
            u0, u1 = u0 + (u1 - u0) * 0.25, u0 + (u1 - u0) * 0.7
        if rng.random() < 0.5:
            u0, u1 = u1, u0
        q = np.arange(k) * 2
        tri = np.vstack([np.stack([q, q + 1, q + 3], 1), np.stack([q, q + 3, q + 2], 1)])
        uv = np.stack([np.tile([u0, u1], k + 1), np.repeat(0.99 - s * 0.98, 2)], 1)
        fn = np.cross(rows[tri[:, 1]] - rows[tri[:, 0]], rows[tri[:, 2]] - rows[tri[:, 0]])
        if (fn * np.repeat(hn, 2, 0)[tri[:, 0]]).sum() < 0:
            tri = tri[:, ::-1]
        vs.append(rows)
        ts.append(tri + o)
        us.append(uv[tri])
        lean = np.repeat(hn, 2, 0) + np.repeat(tan, 2, 0) * 0.18
        lean[0::2] -= e * 0.22
        lean[1::2] += e * 0.22
        ns.append(lean)
        o += len(rows)
    v, n = np.vstack(vs), np.vstack(ns)
    w = np.zeros((len(v), len(body.bones)))
    w[:, [x.lower() for x in body.bones].index("head")] = 1
    print("  locks: %d and %d wisps, %d triangles" % (len(body_of), len(wisp), sum(len(x) for x in ts)))
    return v, np.vstack(ts), np.vstack(us), w, n / np.linalg.norm(n, axis=1, keepdims=True)
