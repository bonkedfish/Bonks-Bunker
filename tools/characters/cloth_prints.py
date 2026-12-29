# cloth_prints - what is printed, woven or sewn on a garment (D-216): plaid, stripes, flowers, tie-dye, patchwork, sequins,
# trims along the edges, reflective bands, buttons. Painted flat in the garment's own layout (metres), shaded by the
# folds of the original picture. Called by cast_textures.garment through build_people. Keys of "dye":
#   print {kind, size [m], colors [[r, g, b] 0..1, ...], ...}, trim {color, width_m, above / below [m from the neck joint]}, bands [{y or x: [from, to] m from the neck
#   joint / the middle, color, front (only there)}], buttons {y: [from, to], n, color, x, r}
# Depends on: numpy, scipy, cast_textures (cloud, step).
import numpy as np
from scipy.spatial import cKDTree


def lay(uv, pos, n):
    """Metres per texel of a garment's layout."""
    e3 = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])
    d = uv[:, 1:] - uv[:, :1]
    return float(np.sqrt(np.linalg.norm(e3, axis=1).sum() / np.abs(d[:, 0, 0] * d[:, 1, 1] - d[:, 0, 1] * d[:, 1, 0]).sum())) / n


def hash2(i, j, k=0):
    h = (i.astype(np.int64) * 374761393 + j.astype(np.int64) * 668265263 + k * 144665) & 0x7fffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
    return ((h ^ (h >> 16)) & 0xffff) / 65535.0


def suits(u, v, c):
    out = np.tile(c[0], (len(u), 1))
    for row in (0, 1):
        uu, vv = u + 0.5 * row, v + 0.5 * row
        i, j = np.floor(uu), np.floor(vv)
        t = 6.28 * (hash2(i, j, 5 + row) - 0.5) * 0.14
        x, y = (uu - i - 0.5) * 3.0, (vv - j - 0.5) * -3.0
        x, y = x * np.cos(t) - y * np.sin(t), x * np.sin(t) + y * np.cos(t)
        which = ((i + 2 * j) % 2 + 2 * row).astype(int)   # heart, club, diamond, spade
        ax = np.abs(x)
        lobe = lambda yy: (np.hypot(ax - 0.33, yy + 0.18) < 0.36) | ((yy > -0.18) & (ax < 0.70 - (yy + 0.18) * 0.72))
        stem = (y > 0.1) & (y < 0.80) & (ax < 0.05 + 0.30 * np.clip(y - 0.35, 0, 1))
        on = np.select([which == 0, which == 1, which == 2], [lobe(y), (np.hypot(x, y + 0.40) < 0.30) | (np.hypot(ax - 0.36, y - 0.14) < 0.30) | (np.hypot(x, y) < 0.16) | stem, ax * 1.45 + np.abs(y) < 0.85], lobe(-y) | stem)
        out = np.where(on[:, None], np.where((which % 2 == 0)[:, None], c[1], c[2]), out)
    if len(c) > 3:
        out = np.where((np.hypot((u + 0.5) % 1 - 0.5, v % 1 - 0.5) < 0.04)[:, None], c[3], out)
    return out


def pattern(s, a, b, p, neck):
    """Colours 0..1 (k, 3) at layout places a, b [m] and body places p."""
    import cast_textures as ct
    kind, size = s["kind"], float(s.get("size", 0.06))
    c = [np.array(x, np.float32) for x in s["colors"]]
    out = np.tile(c[0], (len(a), 1))
    mix = lambda col, k: out * (1 - k[:, None]) + col * k[:, None]
    u, v = a / size, b / size
    fu, fv = u % 1, v % 1
    if kind in ("plaid", "gingham"):
        band = lambda f, m, w: (np.abs(f - m) < w).astype(np.float32)
        tw = 0.8 + 0.2 * (((a + b) / 0.0022) % 1 > 0.5)   # twill
        for f in (fu, fv):
            out = mix(c[1], 0.52 * band(f, 0.28, 0.2))
        for f in (fu, fv):
            if len(c) > 2:
                out = mix(c[2], 0.75 * band(f, 0.72, 0.028))
            if len(c) > 3:
                out = mix(c[3], 0.6 * band(f, 0.28, 0.025))
        out = out * tw[:, None]
    elif kind == "argyle":   # D-227 rhombs of two colours on the cloth, a thin line across them the other way
        d = np.abs(fu - 0.5) * 2 + np.abs(((v * 0.62) % 1) - 0.5) * 2
        turn = (np.floor(u) + np.floor(v * 0.62)).astype(int) % 2
        out = np.where((d < 1.0)[:, None], np.where((turn == 0)[:, None], c[1], c[2]), out)
        q, r = (u + v * 0.62) % 1, (u - v * 0.62) % 1
        out = mix(c[3], 0.85 * ((np.abs(q - 0.5) < 0.022) | (np.abs(r - 0.5) < 0.022)).astype(np.float32))
        out = out * (0.86 + 0.14 * (((a + b * 0.5) / 0.004) % 1 > 0.4))[:, None]   # knitted
    elif kind == "stripes":   # "along": "b" = the layout's other direction; "level": rings round the body by height
        f = {"a": fu, "b": fv}.get(s.get("along", "a"), None)
        if f is None:
            f = (p[:, 1] / size) % 1
        out = mix(c[1], (f < float(s.get("share", 0.5))).astype(np.float32))
        if len(c) > 2:
            out = mix(c[2], (np.abs(f - 0.75) < 0.05).astype(np.float32))
    elif kind == "suits":   # D-217 scattered card suits: colors[0] cloth, [1] hearts and diamonds, [2] spades and clubs, [3] pips between
        d = np.abs(np.diff(a))
        px = float(np.median(d[d > 1e-7])) / size   # a texel; edges softened over four places in it
        out = sum(suits(u + dx * px, v + dy * px, c) for dx, dy in ((-0.3, -0.12), (0.12, -0.3), (0.3, 0.12), (-0.12, 0.3))) / 4
    elif kind == "flowers":   # big blossoms and leaves, each cell of a jittered grid holds one
        for layer, (n_pet, col, r0) in enumerate((("leaf", 1, 0.62), ("leaf", 1, 0.5), ("bloom", 2, 0.46), ("bloom", 3 if len(c) > 4 else 2, 0.36))):
            uu, vv = u + layer * 0.37, v + layer * 0.61
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    i, j = np.floor(uu) + di, np.floor(vv) + dj
                    dx, dy = uu - i - hash2(i, j, 11 + layer), vv - j - hash2(i, j, 31 + layer)
                    on = hash2(i, j, 71 + layer) < 0.8
                    an, r = np.arctan2(dy, dx) + 6.28 * hash2(i, j, 51 + layer), np.hypot(dx, dy)
                    if n_pet == "leaf":
                        e = r0 * (0.35 + 0.65 * np.abs(np.cos(an * 3.5)) ** 0.7) * (0.75 + 0.25 * np.cos(an))
                        out = mix(c[col] * (0.75 if layer else 1.0), (on & (r < e)).astype(np.float32))
                    else:
                        e = r0 * (0.72 + 0.28 * np.abs(np.cos(an * 2.5)))
                        k = (on & (r < e)).astype(np.float32)
                        out = out * (1 - k[:, None]) + (c[col] * (0.75 + 0.4 * r / r0)[:, None]) * k[:, None]
                        out = mix(c[-1], (on & (r < 0.09)).astype(np.float32))
    elif kind == "dots":
        i, j = np.floor(u), np.floor(v)
        odd = (i.astype(int) + j.astype(int)) % 2 == 0
        out = mix(c[1], (odd & (np.hypot(fu - 0.5, fv - 0.5) < float(s.get("share", 0.3)))).astype(np.float32))
    elif kind == "tiedye":
        d = p - np.array([0.02, neck - 0.27, 0])
        r = np.hypot(d[:, 0], d[:, 1]) + 0.05 * (ct.cloud(p, 0.06, 3) - 0.5)
        an = np.arctan2(d[:, 1], d[:, 0])
        t = (r / 0.42 * 2.2 + an / 6.2832 * 2 + 0.25 * (ct.cloud(p, 0.03, 9) - 0.5)) * len(c) / 2
        i = np.floor(t).astype(int)
        k = ct.step(0.25, 0.95, t - np.floor(t))[:, None]
        pal = np.array(c)
        out = pal[i % len(c)] * (1 - k) + pal[(i + 1) % len(c)] * k
        out = out * (0.8 + 0.4 * ct.cloud(p, 0.015, 5))[:, None]
    elif kind == "patchwork":
        pal = np.array(c)
        best, second, who = np.full(len(a), 9.0), np.full(len(a), 9.0), np.zeros(len(a))
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                i, j = np.floor(u) + di, np.floor(v) + dj
                d = np.maximum(np.abs(u - i - 0.2 - 0.6 * hash2(i, j, 1)), np.abs(v - j - 0.2 - 0.6 * hash2(i, j, 2)))
                near = d < best
                second = np.where(near, best, np.minimum(second, d))
                who = np.where(near, hash2(i, j, 3), who)
                best = np.where(near, d, best)
        out = pal[(who * 0.999 * len(c)).astype(int)]
        chk = (np.sin(a / 0.004) * np.sin(b / 0.004) > 0) & (who * 7 % 1 > 0.55)
        lines = (np.sin((a + b) / 0.003) > 0.3) & (who * 13 % 1 > 0.6)
        out = out * np.where(chk, 0.72, 1.0)[:, None] * np.where(lines, 0.82, 1.0)[:, None]
        edge = second - best
        st = (edge < 0.10) & (edge > 0.05) & (((a + b) / 0.008) % 1 < 0.5)
        out = np.where((edge < 0.025)[:, None], out * 0.45, np.where(st[:, None], np.array([0.75, 0.7, 0.6]), out))
    elif kind == "sequins":
        i, j = np.floor(u + 0.5 * (np.floor(v).astype(int) % 2)), np.floor(v)
        h = hash2(i, j, 5)
        fx = (u + 0.5 * (np.floor(v).astype(int) % 2)) % 1
        r = np.hypot(fx - 0.5, fv - 0.5)
        out = c[0] * (0.35 + 0.9 * h ** 2)[:, None] * (1.15 - 0.7 * (r > 0.44))[:, None]
        out = np.where((h > 0.93)[:, None], c[1], out)
    elif kind == "plain":
        pass
    elif kind == "pin":
        out = mix(c[1], ((fu < 0.05)).astype(np.float32) * 0.6)
    return out


def rework(dye, uv, pos, n, rim, neck):
    """The function cast_textures.garment calls. rim: vertices on the open edges of the garment; neck: height of the joint."""
    keys = [k for k in ("print", "trim", "bands", "buttons") if k in dye]
    if not keys:
        return None
    per = lay(uv, pos, n)

    def go(rgb, p, used, ratio):
        jj, ii = np.nonzero(used)
        q, c = p[used], rgb[used]
        fold = np.clip(ratio[used], 0.3, 1.6)[:, None] ** float(dye.get("contrast", 0.6))
        put = lambda k, col: c * (1 - k[:, None]) + np.array(col, np.float32) * 255 * fold * k[:, None]
        if "print" in dye:
            s = dye["print"]
            k = np.full(len(q), float(s.get("mix", 1.0)), np.float32)
            if "above" in s:   # only the part higher than this (m from the neck joint)
                k *= q[:, 1] > neck + s["above"]
            if "dark_only" in s:   # the suit, not the white shirt in the same picture ...
                k *= ratio[used] < s["dark_only"]
            for r in s.get("skip", []):   # ... nor the tie [u0, v0, u1, v1]
                k *= ~((ii / n > r[0]) & (ii / n < r[2]) & (1 - jj / n > r[1]) & (1 - jj / n < r[3]))
            c = c * (1 - k[:, None]) + pattern(s, ii * per, jj * per, q, neck) * 255 * fold * k[:, None]
        for b in dye.get("bands", []):
            k = np.ones(len(q), bool)
            if "y" in b:
                k &= (q[:, 1] - neck > b["y"][0]) & (q[:, 1] - neck < b["y"][1])
            if "x" in b:
                k &= (np.abs(q[:, 0]) > b["x"][0]) & (np.abs(q[:, 0]) < b["x"][1])
            if b.get("front"):
                k &= q[:, 2] > np.median(q[:, 2])
            c = put(k.astype(np.float32), b["color"])
        if "trim" in dye and len(rim):
            t = dye["trim"]
            d = cKDTree(rim).query(q)[0]
            k = np.clip((float(t["width_m"]) - d) / 0.002, 0, 1)
            if "above" in t:   # shared by bodies of different length: no trim at the hem
                k = k * (q[:, 1] > neck + t["above"])
            if "below" in t:   # D-227 only the sleeves: round a small collar it smears
                k = k * (q[:, 1] < neck + t["below"])
            c = put(k, t["color"])
        if "buttons" in dye:
            t = dye["buttons"]
            for y in np.linspace(t["y"][0], t["y"][1], int(t["n"])):
                for sx in ((1, -1) if t.get("double") else (1,)):
                    d = np.hypot(q[:, 0] - sx * float(t.get("x", 0.0)), q[:, 1] - neck - y)
                    k = (d < float(t.get("r", 0.006))) & (q[:, 2] > np.median(q[:, 2]))
                    c = np.where(k[:, None], np.array(t["color"]) * 255, c)
        rgb = rgb.copy()
        rgb[used] = c
        return rgb
    return go
