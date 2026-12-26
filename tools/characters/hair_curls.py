# hair_curls - curly hair that is really curled (D-217): some two hundred ringlets, each a ribbon of strands wound round
# its own lock and falling from the scalp, over a dark undercoat pressed onto the skull. So the curls show in the
# outline and turn with the light, which flat cards can't. Used by build_people.py for a "hair" style with "made": "curls"
# (people.json "hair": numbers below). The picture (curls_picture) is grey: the game tints it.
# Depends on: numpy, scipy, Pillow, cast_textures (scalp_mask, step), garment.
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree

import cast_textures as ct
import garment as ga

LANES = 6        # ribbons side by side in the picture (each its own strands); the undercoat is the right quarter
RIBBONS = 0.75   # share of the picture's width that holds the ribbons


def curls_picture(dst, n=1024):
    """Ribbons run from the top (root) to the bottom (tip); alpha frays their edges and ends."""
    rng = np.random.default_rng(12)
    a, l = np.zeros((n, n), np.float32), np.zeros((n, n), np.float32)
    w = int(n * RIBBONS) // LANES
    y = np.arange(n)
    for k in range(LANES):
        pic, cov = Image.new("L", (w, n), 0), Image.new("L", (w, n), 0)
        dp, dc = ImageDraw.Draw(pic), ImageDraw.Draw(cov)
        strands = 74
        for i in rng.permutation(strands):
            u = (i + 0.5) / strands   # across the ribbon
            edge = abs(u - 0.5) * 2
            wob = 2.5 * np.sin(y / n * 6.28 * rng.uniform(1, 3) + rng.uniform(0, 6)) + (3 + 7 * edge) * np.sin(y / n * 6.28 * rng.uniform(4, 8) + rng.uniform(0, 6)) * 0.5
            x = w * (0.07 + 0.86 * u) + wob
            end = n * (1 - rng.random() ** 2 * 0.22 - 0.10 * edge)
            sub = np.arange(0, int(end), 12)
            tone = 22 + 215 * rng.random() ** 1.5
            q = [(float(x[j]), float(j)) for j in sub]
            dp.line(q, fill=int(tone), width=4)
            if edge < 0.55 or rng.random() < 0.8:
                dc.line(q, fill=255, width=3)
        p = np.asarray(pic.filter(ImageFilter.GaussianBlur(0.7))).astype(np.float32)
        c = np.asarray(cov.filter(ImageFilter.GaussianBlur(0.6))).astype(np.float32)
        across = np.abs(np.linspace(-1, 1, w))
        p = p * (1.08 - 0.40 * across ** 2) * np.interp(y / n, [0, 0.12, 0.5, 1], [0.35, 0.75, 1.0, 1.18])[:, None]
        a[:, k * w:(k + 1) * w], l[:, k * w:(k + 1) * w] = c, p
    x0 = LANES * w
    im = Image.new("L", (n - x0, n), 26)   # undercoat: short dark strokes
    d = ImageDraw.Draw(im)
    for _ in range(9000):
        x, yy, g = rng.random() * (n - x0), rng.random() * n, rng.uniform(5, 16)
        t = rng.uniform(0, 6.28)
        d.line([x, yy, x + g * np.cos(t), yy + g * np.sin(t)], fill=int(rng.uniform(12, 62)), width=2)
    l[:, x0:], a[:, x0:] = np.asarray(im), 255
    flat = np.where(a > 40, l, 60)
    out = np.dstack([flat, flat, flat, a])
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(dst, quality=88, alpha_quality=95, method=4, exact=True)


def scatter(p, gap, seed):
    """Indices of points at least gap(i) apart, taken in random order."""
    out, tree_p = [], []
    for i in np.random.default_rng(seed).permutation(len(p)):
        if not out or np.min(np.linalg.norm(np.array(tree_p) - p[i], axis=1)) > gap[i]:
            out.append(i)
            tree_p.append(p[i])
    return np.array(out)


def build(spec, body, plain_v, at):
    """(v, triangles, uv per corner, weights, normals) of the hair on this head. at: landmarks of the plain body, whose
    vertices are the same (where hair grows is found there)."""
    rng = np.random.default_rng(int(spec.get("seed", 4)))
    mask = ct.scalp_mask(plain_v, at) * (plain_v[:, 1] > at["neck"][1] + 0.03)
    skull = body.v[mask > 0.5]
    mid = np.array([0.0, np.percentile(skull[:, 1], 45), skull[:, 2].mean()])
    head_v, head_n = body.v[body.v[:, 1] > body.joint["neck_01"][1] - 0.02], body.n[body.v[:, 1] > body.joint["neck_01"][1] - 0.02]
    tree = cKDTree(head_v)

    # the undercoat: the scalp itself, lifted a little; thinner at the hairline
    keep = [f for f in body.faces if mask[f].min() > 0.35]
    t, _ = ga.triangles(keep)
    ids = np.unique(t)
    new = -np.ones(len(body.v), int)
    new[ids] = np.arange(len(ids))
    uv0 = np.stack([RIBBONS + 0.01 + 0.23 * (np.arctan2(body.v[ids, 0], body.v[ids, 2] - mid[2]) / 6.284 + 0.5), np.clip((body.v[ids, 1] - mid[1]) * 3.5 + 0.5, 0.02, 0.98)], 1)
    vs = [body.v[ids] + body.n[ids] * (float(spec.get("under_m", 0.007)) * mask[ids])[:, None]]
    ts, us, ns, o = [new[t]], [uv0[new[t]]], [body.n[ids]], len(ids)

    # where locks grow: points on the scalp's triangles
    a, b, c = (body.v[t[:, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    i = rng.choice(len(t), 6000, p=area / area.sum())
    r1, r2 = np.sqrt(rng.random(6000))[:, None], rng.random(6000)[:, None]
    bary = np.hstack([1 - r1, r1 * (1 - r2), r1 * r2])
    root = (body.v[t[i]] * bary[..., None]).sum(1)
    out = (body.n[t[i]] * bary[..., None]).sum(1)
    pm = (mask[t[i]] * bary).sum(1)
    top = body.v[:, 1].max()
    high = ct.step(0.035, 0.085, root[:, 1] - at["eye"][1])          # 1 on top of the head
    fringe = high * ct.step(0.02, 0.06, root[:, 2] - mid[2])
    gap = float(spec.get("gap_m", 0.0125)) * (1.0 + 0.10 * (1 - high))
    pick = scatter(root, np.where(pm > 0.35, gap, 9), int(spec.get("seed", 4)))
    pick = pick[pm[pick] > 0.35]
    long_top, long_side, long_front = (float(spec.get(k, d)) for k, d in (("top_m", 0.085), ("side_m", 0.05), ("front_m", 0.07)))
    rad, wide = float(spec.get("curl_m", 0.0075)), float(spec.get("ribbon_m", 0.0115))
    part = float(spec.get("part_x", 0.018))
    for j, i in enumerate(pick):
        p0, nn = root[i], out[i] / np.linalg.norm(out[i])
        ln = (long_side + (long_top - long_side) * high[i]) * (1 - fringe[i]) + long_front * fringe[i]
        ln *= rng.uniform(0.75, 1.2)
        # falls away from the parting on top, forward in front, down at the sides
        side = np.sign(p0[0] - part + rng.normal(0, 0.006))
        if p0[2] < mid[2] - 0.01:   # behind the crown no parting: any way down
            side = rng.uniform(-1, 1)
        flow = np.array([side * (0.75 - 0.35 * fringe[i]), -0.25, 0.25 + 1.0 * fringe[i] - 0.55 * (p0[2] < mid[2] - 0.02)]) * high[i] + np.array([0.10 * rng.uniform(-1, 1), -1.0, -0.10]) * (1 - high[i])
        flow = flow + rng.normal(0, 0.36, 3)
        r = rad * rng.uniform(0.62, 1.4)
        pitch = float(spec.get("pitch", 2.1)) * r * rng.uniform(0.85, 1.15)
        turns = ln / pitch
        k = max(int(turns * 7.5), 9)
        s = np.linspace(0, 1, k + 1)
        line, d = [p0 + nn * 0.002], nn * float(spec.get("lift", 1.0)) + flow * 0.35
        for q in range(k):
            f = q / k
            want = nn * max(0.55 - 1.5 * f, 0) + flow * (0.5 + 0.5 * f) + np.array([0, -1.5 * f, 0])
            d = d * 0.72 + 0.28 * want / np.linalg.norm(want)
            x = line[-1] + d / np.linalg.norm(d) * ln / k
            dist, h = tree.query(x)   # outside the skull, lower locks nearer to it
            dep = (x - head_v[h]) @ head_n[h]
            low = 0.004 + r * min(f * 5, 1) * 0.95
            if dist < 0.05 and dep < low:
                x = x + head_n[h] * (low - dep)
            line.append(x)
        line = np.array(line)
        line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
        tan = np.gradient(line, axis=0)
        tan /= np.linalg.norm(tan, axis=1, keepdims=True)
        e = np.cross(tan[0], [0.3, 0.2, 1.0])
        e /= np.linalg.norm(e)
        turn = rng.choice([-1, 1])
        ph = rng.uniform(0, 6.28)
        rr = r * np.interp(s, [0, 0.18, 0.7, 1.0], [0.30, 0.95, 1.05, 0.62]) * (1 + 0.14 * np.sin(s * 9 + ph))
        ww = wide * np.interp(s, [0, 0.15, 0.8, 1], [0.85, 1.0, 0.92, 0.45]) * rng.uniform(0.85, 1.2)
        rows, nrm = [], []
        for q in range(k + 1):
            e = e - (e @ tan[q]) * tan[q]
            e /= np.linalg.norm(e)
            g = np.cross(tan[q], e)
            an = turn * s[q] * turns * 6.283 + ph
            n_ = np.cos(an) * e + np.sin(an) * g
            m = line[q] + n_ * rr[q]
            lean = tan[q] * (1 if turn > 0 else 1)
            rows += [m - lean * ww[q] / 2, m + lean * ww[q] / 2]
            nrm += [n_, n_]
        lane = rng.integers(LANES)
        u0, u1 = (lane + 0.02) * RIBBONS / LANES, (lane + 0.98) * RIBBONS / LANES
        if rng.random() < 0.5:
            u0, u1 = u1, u0
        vv = 1 - s * 0.98 - 0.01
        q = np.arange(k) * 2
        tri = np.vstack([np.stack([q, q + 1, q + 3], 1), np.stack([q, q + 3, q + 2], 1)])
        uv = np.stack([np.tile([u0, u1], k + 1), np.repeat(vv, 2)], 1)
        rows, nrm = np.array(rows), np.array(nrm)
        fn = np.cross(rows[tri[:, 1]] - rows[tri[:, 0]], rows[tri[:, 2]] - rows[tri[:, 0]])
        if (fn * nrm[tri[:, 0]]).sum() < 0:   # the ribbon's outside is its front
            tri = tri[:, ::-1]
        vs.append(rows)
        ts.append(tri + o)
        us.append(uv[tri])
        ball = rows - mid
        ball /= np.linalg.norm(ball, axis=1, keepdims=True)
        ns.append(nrm * float(spec.get("round", 0.6)) + ball * 0.6)
        o += len(rows)
    v, n = np.vstack(vs), np.vstack(ns)
    w = np.zeros((len(v), len(body.bones)))
    w[:, [x.lower() for x in body.bones].index("head")] = 1
    print("  curls: %d locks, %d triangles" % (len(pick), sum(len(x) for x in ts)))
    return v, np.vstack(ts), np.vstack(us), w, n / np.linalg.norm(n, axis=1, keepdims=True)
