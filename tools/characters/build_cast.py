# build_cast - makes the game's people (raiders, suits, survivors, wanderers): for everybody in cast.json a body of
# their own (cast_body), community clothes fitted and draped on it (fit_outfits / garment steps), hidden skin and cloth
# cut away, hair moved onto the head, a beard, glasses, and the clothes' textures painted into shared atlases
# (cast_textures). Writes assets/characters/cast/<id>.gltf + .bin and textures/*.png; character_models.json points at them.
#
# Run (repo root): python3.13 tools/characters/build_cast.py --mh <makehuman>/makehuman/data
#     --rig <mpfb2>/src/mpfb/data/rigs/standard/rig.game_engine.json --packs <folder with the unzipped packs: clothes, skins, hair>
#     [ids...] [--steps fit,atlas,skin,write] [--preview dir]     then  Godot --headless --path . --import
# Fitted clothes are kept in --cache, so repainting ("--steps atlas,write") takes seconds. An atlas is painted from the
# first wearer of each cloth.
# Needs: python3.13 with bpy, numpy, scipy, numba, Pillow; MakeHuman + MPFB2 checkouts (CC0 data); the community
# clothes (CC0 / CC-BY, credits in assets/characters/cast/README.md).
import argparse
import glob
import json
import os
import pickle
import sys

import bpy  # noqa: F401
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cast_textures as ct  # noqa: E402
import cloth_clip  # noqa: E402
import garment as ga  # noqa: E402
import mh_body  # noqa: E402
from cast_body import CastBody  # noqa: E402
from fbx_io import FbxFile  # noqa: E402
from fit_outfits import HAND, PARTS, ROOT, cut, fit_piece, past_sleeve  # noqa: E402
from gltf_out import Gltf  # noqa: E402

OUT = os.path.join(ROOT, "assets/characters/cast")
SKINS = os.path.join(PARTS, "textures")
BEARD_CELL = [1024, 1024, 1024]   # in the men's hair atlas
MOVES = ("settle", "idle", "walk_a", "run_a", "run_b", "aim", "throw", "crouch")


def reduce(v, faces, uv, target, keep=None, seams=False):
    """Fewer triangles (Blender's collapse), UVs kept. keep: 0..1 per vertex, 1 = leave alone. seams: merge only
    nearly flat areas inside a UV island (stripes and patches laid over each other in the texture stay straight)."""
    n = sum(len(f) - 2 for f in faces)
    if n <= target:
        return v, faces, uv
    me = bpy.data.meshes.new("r")
    me.from_pydata(v.tolist(), [], [list(map(int, f)) for f in faces])
    me.uv_layers.new(name="uv").data.foreach_set("uv", np.asarray(uv, np.float32).ravel())
    ob = bpy.data.objects.new("r", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio, mod.use_collapse_triangulate = target / n, True
    if seams:
        mod.decimate_type, mod.delimit = "DISSOLVE", {"UV"}
        for deg in range(4, 40, 3):
            mod.angle_limit = np.radians(deg)
            m2 = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
            if sum(len(p.vertices) - 2 for p in m2.polygons) <= target:
                break
        ob.modifiers.new("t", "TRIANGULATE")
    if keep is not None:
        vg = ob.vertex_groups.new(name="k")
        for i in np.nonzero(keep < 1)[0]:
            vg.add([int(i)], float(1 - keep[i]), "REPLACE")
        mod.vertex_group, mod.vertex_group_factor = "k", 1.0
    m2 = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    nv, nuv = np.empty(len(m2.vertices) * 3, np.float32), np.empty(len(m2.loops) * 2, np.float32)
    m2.vertices.foreach_get("co", nv)
    m2.uv_layers[0].data.foreach_get("uv", nuv)
    f2 = [np.array(p.vertices[:]) for p in m2.polygons]
    bpy.data.objects.remove(ob)
    return nv.reshape(-1, 3).astype(float), f2, nuv.reshape(-1, 2).astype(float)


def posed(p, over, body, poses):
    """A surface and the cloth over it, at rest and in `poses` (what ga.covered / ga.poking want)."""
    tr = [ga.triangles(q.faces)[0] for q in over]
    out = [(p.v, [(q.v, t) for q, t in zip(over, tr)])]
    for xf in (body.poses[k] for k in poses):
        out.append((ga.skin(p.v, ga.blend(p.w, xf)), [(ga.skin(q.v, ga.blend(q.w, xf)), t) for q, t in zip(over, tr)]))
    return out


def dress(body, wears, data, packs, keep_skin, show=None):
    """Fits the clothes (innermost first), cuts what is hidden. Returns (pieces, skin faces, their uv). show(clothes): skin
    vertices seen through torn clothes and an open mouth (build_dead.py)."""
    worn, hide = [], set()
    for e in wears:
        g = data["garments"][data["cloth"][e["cloth"]]["garment"]]
        r = dict(data["recipes"][e["recipe"]], **e.get("change", {}))
        src = mh_body.load_mhclo(os.path.join(packs, g["mhclo"]), body.full)
        v, faces, uv = src.v, src.faces, src.uv[src.uvi]
        if "drop_parts_below" in g:   # loose bits smaller than this many vertices (buttons, laces nobody sees)
            lab = ga.parts(faces, len(v))
            big = np.bincount(lab) >= g["drop_parts_below"]
            st = np.concatenate([[0], np.cumsum([len(f) for f in faces])])
            k = [i for i, f in enumerate(faces) if big[lab[f[0]]]]
            uv, faces = np.vstack([uv[st[i]:st[i + 1]] for i in k]), [faces[i] for i in k]
        if e.get("scale"):   # about the garment's middle, e.g. a mask that sits too tight
            v = (v - v.mean(0)) * float(e["scale"]) + v.mean(0)
        if e.get("move"):
            v = v + np.array(e["move"])
        if e.get("drop_m"):   # D-216 a longer hem: the lower half stretched down
            lo, hi = v[:, 1].min(), v[:, 1].max()
            v = v - np.stack([0 * v[:, 0], float(e["drop_m"]) * np.clip(1 - (v[:, 1] - lo) / (0.5 * (hi - lo)), 0, 1), 0 * v[:, 0]], 1)
        used = np.unique(np.concatenate(faces))
        new = -np.ones(len(v), int)
        new[used] = np.arange(len(used))
        v, faces = v[used], [new[f] for f in faces]
        v, faces, uv = reduce(v, faces, uv, int(e.get("tris", g.get("tris", 1e9))), seams=g.get("keep_seams", False))
        p = fit_piece(v, faces, uv, np.zeros(len(v), bool), r, body, [q for q in worn if q.cloth not in e.get("beside", [])])
        if e.get("clip"):   # D-216 waistcoats, shorts, rolled sleeves: cut along a clean line
            before = (p.v, p.faces, p.uv)
            cloth_clip.clip_piece(p, e["clip"], body)
        p.cloth, p.w, p.whole = e["cloth"], ga.limit_weights(p.w), before if e.get("paint_all") else (p.v, p.faces, p.uv)   # whole: painted before the cut
        if r.get("rigid"):   # masks, helmets, glasses: moved by one bone only
            p.w[:] = 0
            p.w[:, [b.lower() for b in body.bones].index(r["rigid"])] = 1
        if r.get("author_hide", 0):
            hide |= {i for i in src.hide if i < mh_body.SKIN_VERTS}
        worn.append(p)
        print("    %-18s %5d triangles" % (e["cloth"], len(ga.triangles(p.faces)[0])))
    for k, p in enumerate(worn):   # inner cloth under outer cloth
        for q in worn[k + 1:]:
            m = float(q.r.get("cut_under_m", 0))
            if m and len(p.faces):
                hid, below = ga.covered(p.v, p.faces, posed(p, [q], body, ("settle",)), 0.07, m, 0.07)
                rim = ga.boundary(q.faces)
                if rim:
                    hid |= ga.poking(p.faces, p.v, below, np.vstack([q.v[l] for l in rim]), posed(p, [q], body, MOVES), 0.035, 0.012)
                cut(p, hid)
    cloth = [p for p in worn if not p.r.get("author_hide") and len(p.faces)]
    hand = body.w[:, [i for i, b in enumerate(body.bones) if b.lower().startswith(HAND)]].sum(1)
    armpit = (np.abs(body.v[:, 1] - body.joint["shoulder"][1]) < 0.22) & (hand < 0.02)
    sleeved = any((body.arm[cKDTree(body.v).query(p.v)[1]] > 0.6).sum() > 20 for p in cloth)
    hid = np.zeros(len(body.v), bool)
    if cloth:
        hid, below = ga.covered(body.v, body.faces, posed(body, cloth, body, ("settle",)), margin=0.022,
                                loose=armpit if sleeved else None, never=past_sleeve(body, cloth) if sleeved else body.arm > 0.15)
        open_ = np.vstack([p.v[l] for p in cloth for l in ga.boundary(p.faces)])
        hid |= ga.poking(body.faces, body.v, below, open_, posed(body, cloth, body, MOVES))
    if keep_skin:   # a wide neckline: all skin down to this far below the neck joint stays, so its cut edge isn't seen
        hid &= ~((body.v[:, 1] > body.joint["neck_01"][1] - keep_skin) & (body.arm < 0.3))
    hid[sorted(hide)] = True
    # the inside of the mouth is never seen: the lips stay closed
    s = type("Skin", (), {})()
    s.v, s.faces, s.uv = body.v, body.faces, body.uv
    mouth = inside_mouth(body)
    if show:
        hid, mouth = hid & ~show(worn), False
    cut(s, hid | mouth)
    return [p for p in worn if len(p.faces)], s


def inside_mouth(body):
    """Skin vertices of the mouth's inside: the reddish islands of the texture layout below the body's (MakeHuman UVs)."""
    uv = np.zeros((len(body.v), 2))
    uv[np.concatenate(body.faces)] = body.uv
    m = body.joint["neck_01"][1]
    face = body.v[(np.abs(body.v[:, 0]) < 0.01) & (body.v[:, 1] > m)][:, 2].max()
    return (body.v[:, 1] > m) & (body.v[:, 2] < face - 0.035) & (((uv[:, 0] > 0.24) & (uv[:, 0] < 0.44) & (uv[:, 1] > 0.16) & (uv[:, 1] < 0.38))
                                 | ((uv[:, 0] < 0.16) & (uv[:, 1] > 0.52) & (uv[:, 1] < 0.66)) | ((uv[:, 0] > 0.74) & (uv[:, 1] < 0.145)))


def hair(spec, body, data, base, root):
    """(v, triangles, uv per corner in the hair atlas, weights) of a hairstyle on this head."""
    h = data["hair"][spec["style"]]
    g = mh_body.load_mhclo(os.path.join(root, h["mhclo"]), body.full)
    v, f, u = reduce(g.v, g.faces, g.uv[g.uvi], int(h.get("tris", 3200)))
    t, l = ga.triangles(f)
    uv = u[l]
    eye = base.joint(body.full, "head")
    c = np.array([0, eye[1], eye[2]])
    v = c + (v - c) * np.array(spec.get("scale", [1, 1, 1])) + np.array(spec.get("move", [0, 0, 0]))
    d, i = cKDTree(body.v).query(v)   # never inside the skull
    dep = ((v - body.v[i]) * body.n[i]).sum(1)
    v = v + body.n[i] * np.where((d < 0.03), np.maximum(0.0025 - dep, 0), 0)[:, None]
    if "flat_above" in spec:   # pressed onto the skull under a hat: [height over the head joint m, thickness m]
        up, th = spec["flat_above"]
        k = ct.step(up, up + 0.02, v[:, 1] - eye[1])[:, None]
        v = v * (1 - k) + (body.v[i] + body.n[i] * th) * k
    w = np.zeros((len(v), len(body.bones)))
    low = [b.lower() for b in body.bones]
    neck = body.joint["neck_01"][1]
    k = ct.step(neck - 0.02, neck + 0.05, v[:, 1])   # what hangs on the shoulders follows them
    w[:, low.index("head")] = k
    w[:, low.index("spine_03")] = 1 - k
    return v, t, cell_uv(uv, h["cell"], 2048), w


def beard(spec, body, base, mh):
    """Layers over the beard area (found on the plain body: same vertices), each with fewer hair ends (beard_picture)."""
    plain = CastBodyLike(base, mh, "male")
    at = ct.landmarks(plain.v, plain.at)
    m = ct.beard_mask(plain.v, at) * ct.beard_part(spec.get("only", ""), plain.v, at)
    keep = [f for f in body.faces if m[f].min() > 0.02]
    t, _ = ga.triangles(keep)
    ids = np.unique(t)
    new = -np.ones(len(body.v), int)
    new[ids] = np.arange(len(ids))
    b, n, k = body.v[ids], body.n[ids], m[ids]
    b = plain.v[ids]   # laid out on the plain face
    mouth = at["mouth"]
    ang = np.arctan2(b[:, 0], b[:, 2] - mouth[2] + 0.085)
    u = np.clip(ang / 3.4 + 0.5, 0.01, 0.99)
    vv = np.clip((b[:, 1] - mouth[1] + 0.13) / 0.22, 0.01, 0.99)
    y0, b = b[:, 1] - mouth[1], body.v[ids]
    ln, down = float(spec["length_m"]), float(spec.get("fall", 0.5))
    vs, ts, us = [], [], []
    layers = int(spec.get("layers", 3))
    for q in range(4 - layers, 4):
        h = ln * (q + 0.6) / 4 * k * (0.7 + 0.6 * (1 - ct.step(-0.05, 0.0, y0)))
        x = b + n * h[:, None]
        x[:, 1] -= down * h * (1 + q / 3)
        vs.append(x)
        ts.append(new[t] + len(ts) * len(ids))
        us.append(np.stack([(u + q % 2) * 0.5, 1 - ((1 - vv) + q // 2) * 0.5], -1)[new[t]])
    w = np.tile(ga.limit_weights(body.w[ids]), (layers, 1))
    return np.vstack(vs), np.vstack(ts), cell_uv(np.vstack(us), BEARD_CELL, 2048), w


def eyes(spec, body, base, mh):
    """Eyeballs (UVs in the shared eye picture) and, if worn, glasses in the same picture: one glossy surface."""
    g = mh_body.load_mhclo(os.path.join(mh, "eyes/low-poly/low-poly.mhclo"), body.full)
    t, l = ga.triangles(g.faces)
    uv = g.uv[g.uvi][l] * 0.5 + np.array({"brown": (0, 0.5), "blue": (0.5, 0.5), "green": (0, 0)}[spec.get("eyes", "brown")])
    v, w = g.v, np.zeros((len(g.v), len(body.bones)))
    if spec.get("glasses"):
        a, b, c = glasses(spec["glasses"], body, base)
        dark = spec["glasses"].get("dark", 1) > 0.5
        if dark:
            t, uv, v = t[:0], uv[:0], v[:0]
        t, uv, v = np.vstack([t, b + len(v)]), np.vstack([uv, c]), np.vstack([v, a])
        w = np.zeros((len(v), len(body.bones)))
    w[:, [q.lower() for q in body.bones].index("head")] = 1
    return v, t, uv, w


def glasses(s, body, base):
    """Plain sunglasses: two curved lenses, a bridge, two temples to the ears. Colours: cells of the eye picture."""
    j = lambda n: body.full[sorted(base.groups[n])].mean(0)
    e = j("joint-l-eye")
    front = body.v[(np.abs(body.v[:, 0]) < 0.012) & (np.abs(body.v[:, 1] - e[1]) < 0.012)][:, 2].max()   # nose root
    ear = j("joint-jaw")[2] - 0.004
    wide = np.abs(body.v[(np.abs(body.v[:, 1] - e[1]) < 0.01) & (np.abs(body.v[:, 2] - ear - 0.02) < 0.015)][:, 0]).max() + 0.003
    lens, frame = (0.62, 0.38), (0.62, 0.12)   # uv of the lens and frame colours
    v, t, uv = [], [], []
    z = lambda x: front + 0.006 - 3.4 * x * x   # the wrap of the front
    rx, ry, cx, cy = float(s.get("rx", 0.027)), float(s.get("ry", 0.0205)), e[0] + 0.001, e[1] - 0.002
    def add(vs, fs, c):
        o = len(v)
        v.extend(vs)
        t.extend([[a + o for a in f] for f in fs])
        uv.extend([[c] * 3 for _ in fs])
    for sx in (1, -1):
        ring = [(cx + rx * np.sign(np.cos(a)) * abs(np.cos(a)) ** 0.62, cy + ry * np.sign(np.sin(a)) * abs(np.sin(a)) ** 0.7 * (1.0 if np.sin(a) > 0 else 1.08)) for a in np.linspace(0, 2 * np.pi, 20, endpoint=False)]
        pts = [(sx * cx, cy, z(cx) + 0.0025)] + [(sx * x, y, z(x)) for x, y in ring]
        fan = [[0, 1 + i, 1 + (i + 1) % 20] if sx > 0 else [0, 1 + (i + 1) % 20, 1 + i] for i in range(20)]
        add(pts, fan, lens)
        rim = [(sx * (cx + (x - cx) * k), cy + (y - cy) * k, z(x) + dz) for k, dz in ((0.96, 0.0012), (1.09, 0.0006), (1.07, -0.003)) for x, y in ring]
        fs = []
        for a in range(2):
            for i in range(20):
                p, q = a * 20 + i, a * 20 + (i + 1) % 20
                fs += [[p, q, q + 20], [p, q + 20, p + 20]]
        add(rim, fs, frame)
        x0, x1 = cx + rx * 1.02, wide   # temple
        prof = [(x0, z(x0), 0.006), (x1 - 0.002, z(x0) - 0.018, 0.0045), (x1, ear, 0.0035), (x1 - 0.001, ear - 0.03, 0.003)]
        pts = []
        for i, (x, zz, hh) in enumerate(prof):
            yy = cy + ry * 0.45 - (0.016 if i == 3 else 0)
            pts += [(sx * x, yy + hh, zz), (sx * x, yy - hh, zz), (sx * (x + 0.0025), yy - hh, zz), (sx * (x + 0.0025), yy + hh, zz)]
        fs = []
        for i in range(3):
            for k in range(4):
                a, b = i * 4 + k, i * 4 + (k + 1) % 4
                fs += [[a, b, b + 4], [a, b + 4, a + 4]]
        add(pts, fs, frame)
    xb = cx - rx * 0.98
    pts = [(x, cy + 0.006 + dy, z(0) + 0.002 * (1 - abs(x) / xb) + 0.001) for x in (-xb, 0, xb) for dy in (0.0022, -0.0022)]
    add(pts, [[0, 1, 3], [0, 3, 2], [2, 3, 5], [2, 5, 4]], frame)
    return np.array(v, float), np.array(t), np.array(uv, float)


def eye_picture(mh, dst, n=1024):
    """Brown / blue / green eyes and the glasses' colours in one picture."""
    im = Image.open(os.path.join(SKINS, "brown_eye.png")).convert("RGB").resize((n // 2, n // 2), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    red = np.clip((a[..., 0] - a[..., 2] - 25) / 40, 0, 1)[..., None]   # the iris
    lum = (a.max(-1, keepdims=True) / 255) ** 0.8
    out = np.zeros((n, n, 3), np.float32)
    h = n // 2
    for (y, x), c in (((0, 0), (92, 58, 34)), ((0, h), (108, 136, 158)), ((h, 0), (104, 112, 78))):
        out[y:y + h, x:x + h] = a * (1 - red) + np.array(c) * lum * 1.9 * red
    out[h:h + h // 2, h:] = (9, 10, 11)     # lenses
    out[h + h // 2:, h:] = (22, 20, 19)     # frames
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(dst)


def cell_uv(uv, cell, size, wrap=1):
    """Garment UVs (v up) into their atlas cell [x, y, w] (pixels from the top left)."""
    x, y, w = cell
    return np.stack([(x + np.clip(uv[..., 0] / wrap, 0, 1) * w) / size, 1 - (y + (1 - np.clip(uv[..., 1], 0, 1)) * w) / size], -1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--mh", required=True)
    ap.add_argument("--rig", required=True)
    ap.add_argument("--packs", required=True)
    ap.add_argument("--steps", default="fit,atlas,skin,write")
    ap.add_argument("--cache", default="/tmp/cast_cache")
    ap.add_argument("--preview", default="")
    a = ap.parse_args()
    os.makedirs(a.cache, exist_ok=True)
    os.makedirs(OUT + "/textures", exist_ok=True)
    data = json.load(open(os.path.join(HERE, "cast.json")))
    base, poses = mh_body.Base(a.mh, a.rig), json.load(open(os.path.join(HERE, "poses.json")))
    ids = a.ids or [k for k, p in data["people"].items() if "wears" in p]
    steps = a.steps.split(",")
    kept = lambda i: os.path.join(a.cache, i + ".pkl")
    bodies = {i: CastBody(base, a.mh, data["people"][i]["body"], poses) for i in ids}
    if "fit" in steps:
        for i in ids:
            print(i)
            pieces, s = dress(bodies[i], data["people"][i]["wears"], data, a.packs, float(data["people"][i].get("keep_skin_m", 0)))
            pickle.dump(([(p.cloth, p.v, p.faces, p.uv, p.w, p.whole) for p in pieces], (s.faces, s.uv)), open(kept(i), "wb"))
    if "atlas" in steps:
        todo = {data["cloth"][e["cloth"]]["atlas"] for i in ids for e in data["people"][i]["wears"]}
        for name in sorted(todo):
            paint_atlas(name, data, base, a, poses, kept)
    if "skin" in steps:
        skins(data, base, a.mh, a.packs, {data["people"][i]["skin"] for i in ids})
        eye_picture(a.mh, OUT + "/textures/cast_eyes_diffuse.png")
        for name in ("hair_men", "hair_women"):
            ct.hair_picture("%s/textures/cast_%s_diffuse.png" % (OUT, name), a.packs,
                            [h for h in data["hair"].values() if h["atlas"] == name], BEARD_CELL if name == "hair_men" else None)
    if "write" in steps:
        for i in ids:
            write(i, data, bodies[i], base, a, kept(i))


def paint_atlas(name, data, base, a, poses, kept):
    size = data["atlases"][name]
    dif, nrm = np.full((size, size, 3), 60, np.float32), np.full((size, size, 3), 128, np.float32)
    nrm[..., 2] = 255
    for c, spec in data["cloth"].items():
        if spec["atlas"] != name:
            continue
        for i, p in data["people"].items():   # its first wearer that has been fitted
            if c in [e["cloth"] for e in p.get("wears", [])] and os.path.exists(kept(i)):
                pieces = [q for q in pickle.load(open(kept(i), "rb"))[0] if q[0] == c]
                if pieces:
                    break
        else:
            print("  nobody fitted wears", c)
            continue
        g = data["garments"][spec["garment"]]
        wv, wf, wuv = pieces[0][5]
        t, l = ga.triangles(wf)
        uv = wuv[l] / np.array([g.get("wrap_u", 1), 1])
        folder = os.path.join(a.packs, os.path.dirname(g["mhclo"]))
        d, n = ct.garment(folder, g, spec.get("dye", {}), uv, wv[t], spec["cell"][2])
        x, y, w = spec["cell"]
        dif[y:y + w, x:x + w], nrm[y:y + w, x:x + w] = d, n
        print("  painted", c)
    for pic, end in ((dif, "diffuse"), (nrm, "normal")):
        Image.fromarray(np.clip(pic, 0, 255).astype(np.uint8)).save("%s/textures/cast_%s_%s.png" % (OUT, name, end))


def skins(data, base, mh, packs, names):
    plain = {}
    for name in sorted(names):
        s = data["skins"][name]
        full = plain[s["sex"]] = plain.get(s["sex"]) or CastBodyLike(base, mh, s["sex"])
        ct.skin(os.path.join(packs, "skins", s["from"]), "%s/textures/cast_skin_%s_diffuse.png" % (OUT, name), s,
                full.v[full.tri], full.uv[full.loops], ct.landmarks(full.v, full.at))
        print("  skin", name)


class CastBodyLike:
    """The plain body of a sex: where on it every texel of the shared skin layout sits."""

    def __init__(self, base, mh, sex):
        from cast_body import macro
        f = FbxFile(os.path.join(PARTS, "body_%s_avg.fbx" % sex))
        m = f.meshes["body_%s_avg" % sex]
        full = macro(base, {"sex": sex, "ancestry": {"caucasian": 1 / 3, "african": 1 / 3, "asian": 1 / 3}})
        full[:, 1] -= full[:mh_body.SKIN_VERTS, 1].min()
        self.v, self.uv = full[:mh_body.SKIN_VERTS], m.uv[m.uvi]
        self.tri, self.loops = ga.triangles(m.faces)
        self.at = lambda n: full[sorted(base.groups[n])].mean(0)


def write(i, data, body, base, a, kept):
    p = data["people"][i]
    pieces, (sf, suv) = pickle.load(open(kept, "rb"))
    lift = max(0.0, -min(q[1][:, 1].min() for q in pieces))   # stands on its soles, not on its bare feet
    up = np.array([0, lift, 0])
    rest = body.rest.copy()
    rest[1:, 1, 3] += lift
    g = Gltf(body.bones, body.parent, rest)
    tx = lambda n: "textures/cast_%s.png" % n
    report = []
    head = np.clip((body.v[:, 1] - body.joint["neck_01"][1] + 0.05) / 0.05, 0, 1)
    want = sum(len(f) - 2 for f in sf)
    v, f, uv = reduce(body.v, sf, suv, int(p.get("skin_tris", 7500)), head * float(p.get("face_keep", 0.55)))
    near = cKDTree(body.v).query(v)[1]
    t, l = ga.triangles(f)
    nn = body.n[near]
    report.append(("skin (was %d)" % want, g.mesh("body_" + i, v + up, t, uv[l], nn, body.w[near], g.material("skin", tx("skin_%s_diffuse" % p["skin"]), rough=0.6))))
    v, t, uv, w = eyes(p, body, base, a.mh)
    report.append(("eyes", g.mesh("Eyes", v + up, t, uv, ga.normals(v, t), w, g.material("eyes", tx("eyes_diffuse"), rough=0.2))))
    top = []
    if p.get("hair"):
        top.append(hair(p["hair"], body, data, base, a.packs))
    if p.get("beard"):
        top.append(beard(p["beard"], body, base, a.mh))
    if top:   # hair and beard in one surface: a beard needs a hairstyle of the men's atlas (or none)
        atlas = data["hair"][p["hair"]["style"]]["atlas"] if p.get("hair") else "hair_men"
        assert not p.get("beard") or atlas == "hair_men", i
        v = np.vstack([q[0] for q in top])
        t = np.vstack([q[1] + o for q, o in zip(top, np.cumsum([0] + [len(q[0]) for q in top]))])
        report.append(("hair", g.mesh("hair_top", v + up, t, np.vstack([q[2] for q in top]), hair_normals(v, t, body),
                                      np.vstack([q[3] for q in top]), g.material("hair", tx(atlas + "_diffuse"), rough=0.6, cut=True))))
    groups = {}
    for q in pieces:
        groups.setdefault(data["cloth"][q[0]]["atlas"], []).append(q)
    for atlas, qs in groups.items():
        vs, ts, us, ns, ws, o = [], [], [], [], [], 0
        for c, v, f, uv, w, _ in qs:
            spec = data["cloth"][c]
            t, l = ga.triangles(f)
            n = ga.normals(v, t)
            _, inv = np.unique(v.round(5), axis=0, return_inverse=True)   # one normal across split seams
            s = np.zeros((inv.max() + 1, 3))
            np.add.at(s, inv.reshape(-1), n)
            vs.append(v)
            ts.append(t + o)
            us.append(cell_uv(uv[l], spec["cell"], data["atlases"][atlas], data["garments"][spec["garment"]].get("wrap_u", 1)))
            ns.append(s[inv.reshape(-1)])
            ws.append(w)
            o += len(v)
        report.append((atlas, g.mesh("cloth_" + atlas, np.vstack(vs) + up, np.vstack(ts), np.vstack(us), np.vstack(ns), np.vstack(ws),
                                     g.material(atlas, tx(atlas + "_diffuse"), tx(atlas + "_normal")))))
    g.save("%s/%s.gltf" % (OUT, i))
    print("%s: %d triangles, %d surfaces  " % (i, sum(r[1][1] for r in report), len(report)) + "  ".join("%s %d" % (n, r[1]) for n, r in report))


def hair_normals(v, t, body):
    """Strand cards lit like the head under them, not like flat cards."""
    c = body.v[body.v[:, 1] > body.joint["neck_01"][1] + 0.06].mean(0)
    n = ga.normals(v, t)
    r = (v - c) / np.linalg.norm(v - c, axis=1, keepdims=True)
    n = np.where((n * r).sum(1, keepdims=True) < 0, -n, n)
    n = 0.35 * n + 0.65 * r
    return n / np.linalg.norm(n, axis=1, keepdims=True)


if __name__ == "__main__":
    main()
