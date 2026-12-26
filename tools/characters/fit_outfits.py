# fit_outfits - dresses the MakeHuman bodies properly, offline and repeatable (D-212). For every outfit in
# outfits.json it takes the untouched MakeHuman export (makehuman_exports/) and writes the game's
# assets/characters/makehuman_parts/<outfit>.fbx:
#   1. the full base body is rebuilt from body_<body>.fbx (mh_body) - it gives the right joints and lets clothes that
#      were exported on another body be moved onto this one;
#   2. each piece of cloth gets its skin weights from the body under it, evened out over the cloth (garment);
#   3. draped pieces are lengthened / loosened as asked, posed with the arms hanging and left to settle there with gravity and friction (cloth_settle); the settled shape is un-skinned back to the rest pose;
#   4. cloth and skin hidden under other cloth are cut away, so nothing pokes through;
#   5. the FBX is patched in place (fbx_io): same names, materials, textures and units, this body's own skeleton.
#
# Run (repo root):  python3.13 tools/characters/fit_outfits.py --mh <makehuman>/makehuman/data
#                       --rig <mpfb2>/src/mpfb/data/rigs/standard/rig.game_engine.json [outfit ids...] [--preview dir]
#   then             Godot --headless --path . --import      (and tests/shirt_fit.tscn, tests/studio.tscn to look)
# Prints per outfit the gap between cloth and skin (cm, half of / 95 % of the vertices are closer) in rest and idle.
# poses.json (written by pose_dump.tscn) is only used for the numbers and the preview: a new idle needs no refit.
# New clothes (raiders, wanderers) from a community pack: copy their textures to makehuman_parts/textures, add an
# outfits.json entry whose "export" is one of the exports of the same body and whose garment has "mhclo" (see the
# note in outfits.json), run this, then point a look / model at the new FBX.
# Needs: python3.13 with bpy, numpy, scipy, numba (pip); MakeHuman and MPFB2 checkouts (CC0 data).
import argparse
import json
import os
import sys

import bpy  # noqa: F401
import numpy as np
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cloth_settle  # noqa: E402
import garment as ga  # noqa: E402
import mh_body  # noqa: E402
from fbx_io import FbxFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
PARTS = os.path.join(ROOT, "assets/characters/makehuman_parts")
EXPORTS = os.path.join(HERE, "makehuman_exports")
SEAT = ("run_a", "aim", "walk_a", "settle", "idle")   # the idle last: it is seen the most
HAND = ("lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


class Body:
    """One build: skin, full base mesh, bones, and its poses as per-bone (3, 4) movements from rest."""

    def __init__(self, build, base, poses):
        f = FbxFile(os.path.join(PARTS, "body_%s.fbx" % build))
        m = f.meshes["body_" + build]
        self.build, self.v, self.w, self.faces, self.bones = build, m.v, m.w, m.faces, f.bones
        self.uv = m.uv[m.uvi]
        self.full = base.rebuild(m.v)
        self.tri, _ = ga.triangles(m.faces)
        self.n = ga.normals(m.v, self.tri)
        self.poses = {k: np.array([p[b.lower()] for b in f.bones]) for k, p in poses[build].items()}
        self.poses["settle"] = self._arms_down(base)
        self.arm = self.w[:, [i for i, b in enumerate(self.bones) if "arm_" in b.lower() or "hand" in b.lower()]].sum(1)
        self.joint = {b: base.joint(self.full, b) for b in ("spine_03", "neck_01", "pelvis")}
        self.joint["hand"] = base.joint(self.full, "hand_l")
        self.joint["shoulder"] = base.joint(self.full, "upperarm_l")

    def form(self, rounds):
        """What cloth lies on: the chest evened out a little, as fabric spans small bumps instead of tracing them."""
        a, v = ga.adjacency(self.faces, len(self.v)), self.v
        chest = np.clip((v[:, 1] - self.joint["pelvis"][1]) / 0.2 - 0.5, 0, 1) * np.clip(1 - self.arm * 3, 0, 1)
        chest = (chest * (v[:, 1] < self.joint["neck_01"][1] - 0.06))[:, None]
        for _ in range(rounds):
            v = v + (a @ v - v) * chest * 0.7
        return v

    def _arms_down(self, base):
        """Trunk at rest, arms hanging a little off the sides: a pose where nothing overlaps, close to every idle."""
        def turn(d, to):   # smallest rotation taking direction d to `to`
            d, to = d / np.linalg.norm(d), to / np.linalg.norm(to)
            x = np.cross(d, to)
            k = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]])
            return np.eye(3) + k + k @ k / (1 + d @ to)
        low = [b.lower() for b in self.bones]
        out = np.tile(np.eye(3, 4), (len(self.bones), 1, 1))
        for side, sx in (("_l", 1.0), ("_r", -1.0)):
            c, s, e, h = (base.joint(self.full, b + side) for b in ("clavicle", "upperarm", "lowerarm", "hand"))
            low_c = (s - c) * [1, 0, 1] + [0, (s - c)[1] - 0.15 * abs(s - c)[0], 0]   # collarbones ~9 deg down, as at ease
            r0 = turn(s - c, low_c)
            s2 = c + r0 @ (s - c)
            r1 = turn(e - s, np.array([sx * 0.3, -1.0, 0.0]))
            e2 = s2 + r1 @ (e - s)
            r2 = turn(h - e, np.array([sx * 0.08, -1.0, 0.22]))
            for i, b in enumerate(low):
                if b == "clavicle" + side:
                    out[i] = np.column_stack([r0, c - r0 @ c])
                elif b.endswith(side) and b.startswith("upperarm"):
                    out[i] = np.column_stack([r1, s2 - r1 @ s])
                elif b.endswith(side) and b.startswith(HAND):
                    out[i] = np.column_stack([r2, e2 - r2 @ e])
        return out


class Piece:
    """One fitted piece of cloth: v (rest), faces, uv per loop, w, recipe r."""


def pick_faces(sel, v, faces, uv_loops, body, taken):
    lab = ga.parts(faces, len(v))
    start = np.concatenate([[0], np.cumsum([len(f) for f in faces])])
    if sel == "sleeved":
        i = cKDTree(body.v).query(v)[1]
        arm = body.arm[i]
        good = {k for k in set(lab) if (arm[lab == k] > 0.5).sum() > 20}
        hit = np.array([lab[f[0]] in good for f in faces])
    elif sel == "rest":
        hit = np.ones(len(faces), bool)
    else:
        c = np.array([uv_loops[a:b].mean(0) for a, b in zip(start, start[1:])])
        hit = (c[:, 0] >= sel[0]) & (c[:, 1] >= sel[1]) & (c[:, 0] <= sel[2]) & (c[:, 1] <= sel[3])
        if len(sel) > 4:   # only what sits below this share of the body's height
            hit &= np.array([v[f][:, 1].mean() for f in faces]) < sel[4] * body.v[:, 1].max()
    return hit & ~taken


def push_out(v, gap, bp, bn, most=9.0, how=1.0):
    """Cloth at least `gap` m outside the surface points under it (and, by `how` 0..1 per vertex, at most `most` m)."""
    for _ in range(3):
        d, i = cKDTree(bp).query(v, k=4)
        k = 1.0 / (d + 0.002) ** 2
        k /= k.sum(1, keepdims=True)
        n = (bn[i] * k[..., None]).sum(1)
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        off = ((v - (bp[i] * k[..., None]).sum(1)) * n).sum(1)
        v = v + n * (np.maximum(gap - off, 0.0) - np.maximum(off - most, 0.0) * how)[:, None]
    return v


def fit_piece(v, faces, uv, seam, r, body, inner):
    """Fits one piece. seam: its vertices shared with another piece (they stay put). inner: pieces it lies over."""
    if r.get("subdivide", 0):
        old = v
        v, faces, uv = ga.subdivide(v, faces, uv, int(r["subdivide"]))
        if seam.any():
            seam = cKDTree(old[seam]).query(v)[0] < 0.004
        else:
            seam = np.zeros(len(v), bool)
    gap = float(r["gap_m"])
    rest_p = np.vstack([body.v] + [q.v for q in inner])
    rest_n = np.vstack([body.n] + [ga.normals(q.v, ga.triangles(q.faces)[0]) for q in inner])
    loops = [l for l in ga.boundary(faces) if len(l) > 7 and not seam[l].any()]
    far = lambda ls: cKDTree(v[np.concatenate(ls)]).query(v)[0] if ls else np.full(len(v), 9.0)
    keep = np.maximum(np.clip(1 - far(loops) / 0.03, 0, 1) * 0.7, seam * 1.0)
    p = Piece()
    p.faces, p.uv, p.r = faces, uv, r
    if not r["drape"]:
        p.v = np.where(seam[:, None], v, push_out(v, gap, rest_p, rest_n))
        p.w = ga.body_weights(p.v, faces, body.v, body.w, int(r["smooth"]), keep)
        return p
    if r.get("tuck_band_m") and seam.any():   # blousing over the belt laid out flat again
        v, low = ga.relay(v, faces, seam, float(r["tuck_band_m"]))
        v = np.where((low > 0)[:, None], push_out(v, gap, rest_p, rest_n), v)
    neck = [l for l in loops if v[l][:, 1].mean() > body.joint["neck_01"][1] - 0.12 and abs(v[l][:, 0].mean()) < 0.04]
    hem = [l for l in loops if v[l][:, 1].mean() < body.joint["spine_03"][1] and abs(v[l][:, 0].mean()) < 0.04]
    dn = far(neck)
    keep = np.maximum(keep, np.clip(1 - dn / 0.05, 0, 1))
    # the pattern: longer and looser below the chest
    arm = ga.body_weights(v, faces, body.v, np.stack([body.arm, 1 - body.arm], 1), 3)[:, 0]
    keep = np.maximum(keep, np.clip(arm * 2 - 0.9, 0, 1))   # a sleeve moves with its arm; only the armpit is evened out
    trunk = np.clip(1 - arm * 2, 0, 1)
    pat, thick = v.copy(), np.full(len(v), gap)
    if hem:
        y0, y1 = v[hem[0]][:, 1].mean(), body.joint["spine_03"][1] + 0.02
        down = np.clip((y1 - v[:, 1]) / (y1 - y0), 0, 1) * trunk
        pat[:, 1] -= float(r.get("length_m", 0)) * down
        s = 1 + (float(r.get("waist_scale", 1)) - 1) * np.clip(down * 1.6, 0, 1)
        zc = np.median(v[trunk > 0.5][:, 2])
        if r.get("straight"):   # hangs from the chest toward the hem instead of following the waist in
            s = s * (1 + (tube(v, trunk > 0.5, y0, y1) - 1) * float(r["straight"]) * trunk)
        pat[:, 0] *= s
        pat[:, 2] = zc + (pat[:, 2] - zc) * s
        thick += (float(r.get("hem_gap_m", gap)) - gap) * down ** 2
    p.w = ga.body_weights(pat, faces, body.v, body.w, int(r["smooth"]), keep)
    down_xf = body.poses["settle"]
    m = ga.blend(p.w, down_xf)
    start = ga.skin(pat, m)
    bp = ga.skin(body.form(int(r.get("span", 0))), ga.blend(body.w, down_xf))
    if r.get("shoulder_in_m"):
        bp = slope_shoulders(bp, body, down_xf, float(r["shoulder_in_m"]), int(r.get("shoulder_round", 4)),
                             start[np.concatenate(neck)] if neck else [])
    surf, surf_n, surf_arm = [bp], [ga.normals(bp, body.tri)], [body.arm]
    for q in inner:
        qp = ga.skin(q.v, ga.blend(q.w, down_xf))
        surf.append(qp)
        surf_n.append(ga.normals(qp, ga.triangles(q.faces)[0]))
        surf_arm.append(body.arm[cKDTree(body.v).query(q.v)[1]])
    pin = np.clip(1 - dn / 0.03, 0, 1) * float(r.get("collar_pin", 0.5))
    pin = np.maximum(pin, np.clip(1 - far([np.nonzero(seam)[0]] if seam.any() else []) / 0.015, 0, 1))
    if hem and r.get("hem_pin"):
        pin = np.maximum(pin, np.clip(1 - far(hem) / 0.04, 0, 1) * float(r["hem_pin"]))
    if loops and r.get("rim_pin"):   # every open edge: zips, plackets, cuffs
        pin = np.maximum(pin, np.clip(1 - far(loops) / 0.012, 0, 1) * float(r["rim_pin"]))
    pin = np.maximum(pin, float(r.get("hold", 0)))
    if r.get("tuck_band_m") and seam.any():
        pin = np.maximum(pin, low * 0.3)
    top = shoulder_cap(start, body, down_xf)
    cling = top * float(r.get("shoulder_cling", 0)) * np.clip((dn - 0.02) / 0.05, 0, 1)
    if r.get("waist_cling"):
        lowest = far([np.nonzero(seam)[0]] if seam.any() else hem)
        cling = np.maximum(cling, np.clip(1.5 - lowest / 0.08, 0, 1) * float(r["waist_cling"]))
    x = cloth_settle.settle(start, pat, faces, np.vstack(surf), np.vstack(surf_n),
                            np.concatenate(surf_arm), arm, thick, pin, start,
                            seconds=float(r.get("seconds", 2.5)), bend=float(r.get("bend", 3e-4)),
                            mu=float(r.get("friction", 0.6)), cling=cling)
    e = cloth_settle.constraints(faces)[0]
    long_ = lambda q: np.linalg.norm(q[e[:, 0]] - q[e[:, 1]], axis=1)
    p.stretch = np.percentile(long_(x) / np.maximum(long_(pat), 1e-4), [1, 99])
    p.v = ga.unskin(x, m)
    p.v, under = ga.seat(p.v, p.w, (far(loops) < 0.05) & ~(far(hem) < 0.05), body.v, body.w, body.tri,
                         [body.poses[k] for k in SEAT], gap * 0.7)
    print("  cloth beside the neck / sleeve openings still under the skin: " + "  ".join("%s %d" % q for q in zip(SEAT, under)))
    return p


def tube(v, who, y0, y1):
    """Per vertex: how much wider the ring at its height must be to make a straight tube from the chest y1 to y0."""
    ys = np.linspace(y0, y1, 13)
    half = np.array([np.percentile(np.abs(v[who & (np.abs(v[:, 1] - y) < 0.02)][:, 0]), 95) for y in ys])
    want = np.maximum(half, np.interp(ys, [y0, y1], [half[:2].mean(), half[-2:].mean()]))
    return np.where((v[:, 1] > y0) & (v[:, 1] < y1), np.interp(v[:, 1], ys, want / half), 1.0)


def shoulder_cap(q, body, xf):
    """0..1 per point: how near it is to the outer top of a shoulder in the pose xf."""
    out = np.zeros(len(q))
    for side, sx in (("_l", 1), ("_r", -1)):
        m = xf[body.bones.index("upperarm" + side)]
        s = m[:, :3] @ (body.joint["shoulder"] * [sx, 1, 1]) + m[:, 3]
        d = (q - s - [sx * 0.025, 0.03, 0.0]) / [0.075, 0.075, 0.09]
        out = np.maximum(out, np.clip(1.4 - np.linalg.norm(d, axis=1), 0, 1))
    return out


def slope_shoulders(bp, body, xf, depth, rounds, neck):
    """The posed body with its shoulders rounded off: linear skinning pushes the deltoid up and out into a square
    corner when the arms come down from the A-pose; under a sleeve nobody sees the skin, so the cloth may lie where a
    real shoulder would. depth: m taken off the corner, rounds: evening out,
    neck: points of the neckline (the skin beside it shows, so nothing changes within 2 cm of it)."""
    top = shoulder_cap(bp, body, xf)
    soft = top * top * (3 - 2 * top)
    if len(neck):
        soft = soft * np.clip((cKDTree(neck).query(bp)[0] - 0.02) / 0.05, 0, 1)
    a, v = ga.adjacency(body.faces, len(bp)), bp
    for _ in range(rounds):
        v = v + (a @ v - v) * soft[:, None] * 0.6
    return v + np.stack([-np.sign(bp[:, 0]) * 0.75, np.full(len(bp), -0.65), np.zeros(len(bp))], 1) * (soft * depth)[:, None]


def gaps(p, body, pose):
    """Distance cloth - skin in `pose`: {region: (half, 95 %) cm}."""
    xf = body.poses.get(pose)
    bp, x = body.v, p.v
    if xf is not None:
        bp, x = ga.skin(body.v, ga.blend(body.w, xf)), ga.skin(p.v, ga.blend(p.w, xf))
    d, i = cKDTree(bp).query(x)
    y = p.v[:, 1]
    a = body.arm[i]
    lo, hi = body.joint["pelvis"][1], body.joint["neck_01"][1]
    t = (y - lo) / (hi - lo)
    regions = {"sleeve": a > 0.6, "shoulder": (a <= 0.6) & (t > 0.72), "chest": (a <= 0.6) & (t > 0.45) & (t <= 0.72),
               "waist": (a <= 0.6) & (t > 0.1) & (t <= 0.45), "hips": (a <= 0.6) & (t <= 0.1) & (t > -0.2)}
    return {k: tuple(np.percentile(d[s], [50, 95]) * 100) for k, s in regions.items() if s.sum() > 10}


def cut(p, hidden):
    """Removes the faces of a piece whose vertices are all hidden."""
    keep = [k for k, f in enumerate(p.faces) if not hidden[f].all()]
    start = np.concatenate([[0], np.cumsum([len(f) for f in p.faces])])
    p.uv = np.vstack([p.uv[start[k]:start[k + 1]] for k in keep])
    p.faces = [p.faces[k] for k in keep]


def fit_outfit(name, spec, body, base, recipes, folder):
    f = FbxFile(os.path.join(EXPORTS, spec.get("export", name) + ".fbx"))
    skel = FbxFile(os.path.join(EXPORTS, "outfit_casual_%s.fbx" % body.build))  # the exports with their body's own rig
    head = skel.bones.index("neck_01")
    assert np.abs(skel.link_xf[head][:3, 3] - body.joint["neck_01"]).max() < 1e-3, "skeleton isn't this body's"
    f.take_skeleton(skel)
    bind = FbxFile(os.path.join(PARTS, "body_%s.fbx" % body.build))
    bind.take_skeleton(skel)
    bind = bind.matrices()
    assert f.bones == body.bones
    worn, out = [], []
    for g in spec["garments"]:
        if "mhclo" in g:
            f.clone_mesh(g["like"], g["mesh"], g.get("diffuse"), g.get("normal"))
            src = mh_body.load_mhclo(os.path.expanduser(g["mhclo"]), body.full)
            v, faces, uv = src.v, src.faces, src.uv[src.uvi]
        else:
            m = f.meshes[g["mesh"]]
            v, faces, uv = m.v, m.faces, m.uv[m.uvi]
            if g["made_for"] == "neutral":
                v = ga.move_to_body(v, base.neutral(), body.full)
        taken, mine = np.zeros(len(faces), bool), []
        start = np.concatenate([[0], np.cumsum([len(q) for q in faces])])
        picks = [None] * len(g["parts"])
        for order in (False, True):   # "rest" last, whatever its place in the dressing order
            for k, ps in enumerate(g["parts"]):
                if (ps["pick"] == "rest") == order:
                    picks[k] = pick_faces(ps["pick"], v, faces, uv, body, taken)
                    taken |= picks[k]
        used = [set(np.concatenate([faces[i] for i in np.nonzero(h)[0]]).tolist()) for h in picks]
        for k, ps in enumerate(g["parts"]):
            ids = np.array(sorted(used[k]))
            new = -np.ones(len(v), int)
            new[ids] = np.arange(len(ids))
            others = set().union(*[u for j, u in enumerate(used) if j != k]) if len(used) > 1 else set()
            seam = np.array([i in others for i in ids])
            if ps["recipe"] == "drop":   # a piece of the export this outfit doesn't wear
                continue
            fs = [new[faces[i]] for i in np.nonzero(picks[k])[0]]
            fuv = np.vstack([uv[start[i]:start[i + 1]] for i in np.nonzero(picks[k])[0]])
            p = fit_piece(v[ids], fs, fuv, seam, dict(recipes[ps["recipe"]], **ps.get("change", {})), body, worn)
            worn.append(p)
            mine.append(p)
        out.append((g["mesh"], mine))
    def look(p, over, poses=("settle",)):   # a surface and the cloth over it, at rest and posed
        tr = [ga.triangles(q.faces)[0] for q in over]
        out = [(p.v, [(q.v, t) for q, t in zip(over, tr)])]
        for xf in (body.poses[k] for k in poses):
            out.append((ga.skin(p.v, ga.blend(p.w, xf)), [(ga.skin(q.v, ga.blend(q.w, xf)), t) for q, t in zip(over, tr)]))
        return out
    moves = ("settle", "idle", "walk_a", "run_a", "run_b", "aim", "throw", "crouch")
    for k, p in enumerate(worn):   # inner cloth under outer cloth
        for q in worn[k + 1:]:
            if q.r.get("cut_under_m"):
                hid, below = ga.covered(p.v, p.faces, look(p, [q]), 0.07, float(q.r["cut_under_m"]), 0.07)
                rim = np.vstack([q.v[l] for l in ga.boundary(q.faces)])
                cut(p, hid | ga.poking(p.faces, p.v, below, rim, look(p, [q], moves), 0.035, 0.012))
    for mesh in [k for k, mine in out if not mine]:
        f.drop_mesh(mesh)
    for mesh, mine in [o for o in out if o[1]]:
        off = np.cumsum([0] + [len(p.v) for p in mine])
        v = np.vstack([p.v for p in mine])
        fs = [q + o for p, o in zip(mine, off) for q in p.faces]
        n = ga.normals(v, ga.triangles(fs)[0])
        _, inv = np.unique(v.round(5), axis=0, return_inverse=True)
        s = np.zeros((inv.max() + 1, 3))
        np.add.at(s, inv, n)
        n = s[inv] / (np.linalg.norm(s[inv], axis=1, keepdims=True) + 1e-9)
        f.set_mesh(mesh, v, fs, np.vstack([p.uv for p in mine]), n, np.vstack([p.w for p in mine]), bind)
    skin_mesh = next(k for k in f.meshes if k.startswith("outfit_"))
    old = f.meshes[skin_mesh].v    # skin already removed by the export stays removed only where cloth covers it
    hand = body.w[:, [i for i, b in enumerate(body.bones) if b.lower().startswith(HAND)]].sum(1)
    armpit = (np.abs(body.v[:, 1] - body.joint["shoulder"][1]) < 0.22) & (hand < 0.02)
    sleeved = any((body.arm[cKDTree(body.v).query(p.v)[1]] > 0.6).sum() > 20 for p in worn)
    bare = past_sleeve(body, worn) if sleeved else body.arm > 0.15
    hid, below = ga.covered(body.v, body.faces, look(body, worn), margin=float(spec.get("skin_margin_m", 0.022)),
                            loose=armpit if sleeved else None, never=bare)
    open_ = np.vstack([p.v[l] for p in worn for l in ga.boundary(p.faces)])
    hid |= ga.poking(body.faces, body.v, below, open_, look(body, worn, moves))
    hid |= under_shoes(body, f, old)
    s = Piece()
    s.v, s.w, s.uv, s.faces = body.v, body.w, body.uv, body.faces
    cut(s, hid)
    f.set_mesh(skin_mesh, s.v, s.faces, s.uv, body.n, ga.limit_weights(s.w, 8), bind)
    path = os.path.join(folder, name + ".fbx")
    f.save(path)
    for k, p in enumerate(worn):
        if hasattr(p, "stretch"):
            print("  piece %d cloth stretched to %.2f .. %.2f of its pattern (1 %% .. 99 %%)" % ((k,) + tuple(p.stretch)))
        for pose in ("rest", "idle"):
            print("  piece %d %-4s " % (k, pose) + "  ".join("%s %.1f/%.1f" % (r, a, b) for r, (a, b) in gaps(p, body, pose).items()))
    print("  cloth %d vertices, skin %d of %d faces -> %s" % (sum(len(p.v) for p in worn), len(s.faces), len(body.faces), path))
    return worn, s


def past_sleeve(body, worn):
    """Arm skin beyond the sleeve hems: always kept, even where the hanging arm lies against the shirt."""
    out = np.zeros(len(body.v), bool)
    tree = cKDTree(body.v)
    for side, sx in (("_l", 1), ("_r", -1)):
        a, b = body.joint["shoulder"] * [sx, 1, 1], body.joint["hand"] * [sx, 1, 1]
        along = lambda q: (q - a) @ (b - a) / np.linalg.norm(b - a)
        rims = [p.v[l] for p in worn for l in ga.boundary(p.faces) if len(l) > 7
                and np.median(body.arm[tree.query(p.v[l])[1]]) > 0.6 and p.v[l][:, 0].mean() * sx > 0]
        if rims:
            rim = np.vstack(rims)
            near = cKDTree(rim).query(body.v)[1]
            out |= (body.v[:, 0] * sx > 0) & (body.arm > 0.5) & (along(body.v) > along(rim)[near] - 0.004)
    return out


def under_shoes(body, f, old):
    """Skin the export had removed below the ankles (the feet inside the shoes)."""
    d = cKDTree(old).query(body.v)[0]
    return (d > 1e-4) & (body.v[:, 1] < 0.25)


def preview(name, worn, skin, body, out):
    """Quick grey pictures of the fit in several poses (no game needed)."""
    from fit_preview import sheet
    sheet(os.path.join(out, name + ".png"), worn, skin, body)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("outfits", nargs="*")
    ap.add_argument("--mh", required=True, help="makehuman/makehuman/data")
    ap.add_argument("--rig", required=True, help="MPFB2 rig.game_engine.json")
    ap.add_argument("--recipes", default=os.path.join(HERE, "outfits.json"))
    ap.add_argument("--preview", default="", help="folder for quick pictures")
    ap.add_argument("--out", default=PARTS, help="where the FBX files go")
    a = ap.parse_args()
    data = json.load(open(a.recipes))
    base = mh_body.Base(a.mh, a.rig)
    poses = json.load(open(os.path.join(HERE, "poses.json")))
    bodies = {}
    for name in a.outfits or data["outfits"]:
        spec = data["outfits"][name]
        body = bodies.setdefault(spec["body"], None) or Body(spec["body"], base, poses)
        bodies[spec["body"]] = body
        print(name)
        worn, skin = fit_outfit(name, spec, body, base, data["recipes"], a.out)
        if a.preview:
            preview(name, worn, skin, body, a.preview)


if __name__ == "__main__":
    main()
