# cloth_clip - cuts a fitted garment along clean lines (D-216), so one shirt becomes a waistcoat, trousers become shorts
# and sleeves end at the elbow. Rules (people.json "clip", one after the other):
#   {"leg": m}      keeps what is higher than m above the ground
#   {"hem": m}      keeps what is higher than the hip joint + m
#   {"top": m}      keeps what is lower than the neck joint + m
#   {"sleeve": t}   arms end at t (0 shoulder .. 1 wrist); {"cuffs": t}: only what lies beyond t stays (sleeve cuffs)
#   {"vneck": [m, w]}  a V in front: its point m below the neck joint, w half as wide at the neck
#   {"open": w}     open in front, w half the gap; {"open": w, "to": m}: only above hip + m
#   {"points": [m, w]}  a waistcoat's hem: two points m lower than its middle, at w beside it
# Used by build_cast.dress. Depends on: numpy, garment.
import numpy as np

import garment as ga


def along_arm(v, body):
    """0 at the shoulder .. 1 at the wrist for places on the arms, negative on the trunk."""
    s, h = body.joint["shoulder"], body.joint["hand"]
    d = h - s
    x = np.abs(v[:, 0])
    p = np.stack([x, v[:, 1], v[:, 2]], 1) - s
    t = (p @ d) / (d @ d)
    off = np.linalg.norm(p - t[:, None] * d, axis=1)
    return np.where(off < 0.16, t, -1.0)


def field(rule, v, body):
    """Kept where > 0."""
    hip, neck = body.joint["pelvis"][1], body.joint["neck_01"][1]
    x, y, front = np.abs(v[:, 0]), v[:, 1], v[:, 2] > body.joint["neck_01"][2] + 0.01
    if "leg" in rule:
        return y - rule["leg"]
    if "points" in rule:
        low, w = rule["points"]
        return y - (hip + rule["at"] - low * np.clip(1 - np.abs(x - w) / w, 0, 1) * front)
    if "hem" in rule:
        return y - hip - rule["hem"]
    if "top" in rule:
        return neck + rule["top"] - y
    if "sleeve" in rule:
        return rule["sleeve"] - along_arm(v, body)
    if "cuffs" in rule:
        return along_arm(v, body) - rule["cuffs"]
    if "vneck" in rule:
        deep, w = rule["vneck"]
        f = x - w * (y - (neck - deep)) / deep
        return np.where(front, f, 1.0)
    if "open" in rule:
        f = x - rule["open"]
        if "to" in rule:
            f = np.maximum(f, hip + rule["to"] - y)
        return np.where(front, f, 1.0)
    raise ValueError(rule)


def clip(v, faces, uv, w, f):
    """Triangles cut where f crosses 0; new vertices get their place, uv and weights in between."""
    t, l = ga.triangles(faces)
    uvt, out_t, out_uv, extra, made = uv[l], [], [], [], {}
    n = len(v)
    for tri, tuv in zip(t, uvt):
        k = f[tri] > 0
        if k.all():
            out_t.append(tri)
            out_uv.append(tuv)
            continue
        if not k.any():
            continue
        poly, puv = [], []
        for a in range(3):
            b = (a + 1) % 3
            if k[a]:
                poly.append(tri[a])
                puv.append(tuv[a])
            if k[a] != k[b]:
                i, j = int(tri[a]), int(tri[b])
                key = (min(i, j), max(i, j))
                s = f[key[0]] / (f[key[0]] - f[key[1]])
                if key not in made:
                    made[key] = n + len(extra)
                    extra.append((key[0], key[1], s))
                r = f[i] / (f[i] - f[j])
                poly.append(made[key])
                puv.append(tuv[a] * (1 - r) + tuv[b] * r)
        for a in range(1, len(poly) - 1):
            out_t.append(np.array([poly[0], poly[a], poly[a + 1]]))
            out_uv.append(np.array([puv[0], puv[a], puv[a + 1]]))
    if extra:
        i, j, s = np.array([e[0] for e in extra]), np.array([e[1] for e in extra]), np.array([e[2] for e in extra])[:, None]
        v, w = np.vstack([v, v[i] * (1 - s) + v[j] * s]), np.vstack([w, w[i] * (1 - s) + w[j] * s])
    t = np.array(out_t)
    used = np.unique(t)
    new = -np.ones(len(v), int)
    new[used] = np.arange(len(used))
    return v[used], [np.array(q) for q in new[t]], np.vstack(out_uv), w[used]


def clip_piece(p, rules, body):
    for r in rules:
        p.v, p.faces, p.uv, p.w = clip(p.v, p.faces, p.uv, p.w, field(r, p.v, body))
