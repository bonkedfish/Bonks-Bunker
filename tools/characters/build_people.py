# build_people - D-216: makes the random-event people (ev_*) and the casino / club cast (cas_*) of people.json, each a
# person of their own: body and face (cast_body), clothes fitted, cut and printed (build_cast.dress, cloth_clip,
# cloth_prints), hair, beard, and modelled hats, badges, bags, things in the hand (cast_gear). One clothes atlas per
# group of people, so a person is 4-5 surfaces: skin, eyes, hair, clothes, gear.
# Writes assets/characters/cast/<id>.gltf + .bin, textures/ppl_*, and their entries of data/art/character_models.json
# (between the other entries' text, nothing else is touched).
#
# Run (repo root): python3.13 tools/characters/build_people.py --ext <folder with makehuman, mpfb2, data (unzipped packs)>
#     [ids...] [--steps fit,atlas,skin,write,models] [--preview dir]      then  Godot --headless --path . --import,
#     tests/bake_char_ao.tscn -- --ids=<ids> --force, --import again.
# Fits are kept in --cache: repainting or new gear ("--steps atlas,write") takes seconds.
# Needs: what build_cast.py needs.
import argparse
import json
import os
import pickle
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_cast as bc  # noqa: E402
import cast_body  # noqa: E402
import cast_gear  # noqa: E402
import cast_textures as ct  # noqa: E402
import cloth_clip  # noqa: E402
import cloth_prints  # noqa: E402
import garment as ga  # noqa: E402
import gear_kit  # noqa: E402
import hair_curls  # noqa: E402
import hair_locks  # noqa: E402
import mh_body  # noqa: E402
import tattoos  # noqa: E402
from cast_body import CastBody  # noqa: E402
from gltf_out import Gltf  # noqa: E402

OUT, ROOT = bc.OUT, bc.ROOT
MODELS = os.path.join(ROOT, "data/art/character_models.json")
SHOE_STRIP = 384   # px at the bottom of an atlas that holds the shoes (leather detail in game)


def load(packs):
    """people.json with cast.json's garments, recipes, hair and skins underneath; clothes written out per wearer."""
    data = json.load(open(os.path.join(HERE, "cast.json")))
    dead = json.load(open(os.path.join(HERE, "dead_people.json")))
    ppl = json.load(open(os.path.join(HERE, "people.json")))
    data["own_skins"], data["own_hair"] = ppl["skins"], ppl["hair"]
    data["garments"] = {**dead["garments"], **data["garments"], **ppl["garments"]}
    for k in ("recipes", "skins", "hair"):
        data[k].update(ppl[k])
    data["cloth"] = {}
    for k, c in ppl["cloth"].items():
        data["cloth"][k] = dict(c)
    for i, p in ppl["people"].items():
        for n, e in enumerate(p["wears"]):
            if "cloth" not in e:
                e["cloth"] = "%s_%d" % (i, n)
                data["cloth"][e["cloth"]] = {k: e[k] for k in ("garment", "dye", "px") if k in e}
            data["cloth"][e["cloth"]].setdefault("dye", {})
            g = data["cloth"][e["cloth"]]["garment"]
            if g not in data["garments"]:
                data["garments"][g] = find(packs, g)
    data["people"] = ppl["people"]
    data["note"] = ppl["note"]
    return data


def find(packs, name):
    """A garment by its folder's name: pictures as its material file says."""
    d = os.path.join(packs, "clothes", name)
    f = os.listdir(d)
    g = {"mhclo": "clothes/%s/%s" % (name, [x for x in f if x.endswith(".mhclo")][0])}
    mat = open(os.path.join(d, [x for x in f if x.endswith(".mhmat")][0]), errors="replace").read()
    for key, word in (("diffuse", "diffuseTexture"), ("normal", "normalmapTexture")):
        m = re.search(r"^\s*%s\s+(\S+)" % word, mat, re.M)
        if m and os.path.basename(m.group(1)) in f:
            g[key] = os.path.basename(m.group(1))
    return g


def is_shoe(data, c):
    return bool(re.search("shoe|boot|oxford|monk|sneaker|sandal|loafer|flats|flatshoe", data["cloth"][c]["garment"]))


def pack(data, group):
    """Cells of an atlas: [x, y, size] per cloth worn in this group. Shoes in the strip at the bottom."""
    people = [i for i, p in data["people"].items() if p["atlas"] == group]
    cl = sorted({e["cloth"] for i in people for e in data["people"][i]["wears"]}, key=lambda c: (-int(data["cloth"][c].get("px", 900)), c))
    shoes = [c for c in cl if is_shoe(data, c)]
    rest = [c for c in cl if c not in shoes]
    out = {}
    w = min(SHOE_STRIP, 2048 // max(len(shoes), 1) // 8 * 8)
    for k, c in enumerate(shoes):
        out[c] = [k * w, 2048 - SHOE_STRIP, w]
    scale = 1.4
    while True:   # rows of squares, as big as fits
        x = y = row = 0
        ok = True
        cells = {}
        for c in rest:
            s = min(int(int(data["cloth"][c].get("px", 900)) * scale) // 8 * 8, 1024)
            if x + s > 2048:
                x, y = 0, y + row
                row = 0
            if y + s > 2048 - SHOE_STRIP:
                ok = False
                break
            cells[c] = [x, y, s]
            x, row = x + s, max(row, s)
        if ok:
            return {**out, **cells}
        scale *= 0.97


def paint(data, group, a, base, bodies, kept, cells):
    dif, nrm = np.full((2048, 2048, 3), 60, np.float32), np.full((2048, 2048, 3), 128, np.float32)
    nrm[..., 2] = 255
    for c, cell in cells.items():
        spec = data["cloth"][c]
        pieces, i = None, ""
        for k, p in data["people"].items():   # painted from the wearer who shows most of it (long sleeves)
            if p["atlas"] == group and c in [e["cloth"] for e in p["wears"]] and os.path.exists(kept(k)):
                got = [q for q in pickle.load(open(kept(k), "rb"))[0] if q[0] == c]
                if got and (pieces is None or whole_area(got[0]) > whole_area(pieces[0]) * 1.03):
                    pieces, i = got, k
        if pieces is None:
            print("  nobody fitted wears", c)
            continue
        g = data["garments"][spec["garment"]]
        wv, wf, wuv = pieces[0][5]
        t, l = ga.triangles(wf)
        uv = wuv[l] / np.array([g.get("wrap_u", 1), 1])
        rim = edge_points(wv, t)
        dye = dict({"fade": 0.3, "grime": 0.25, "dust": 0.3, "seed": abs(hash_(c)) % 900}, **spec.get("dye", {}))
        d, n = ct.garment(os.path.join(a.packs, os.path.dirname(g["mhclo"])), g, dye, uv, wv[t], cell[2],
                          cloth_prints.rework(dye, uv, wv[t], cell[2], rim, bodies(i).joint["neck_01"][1]))
        x, y, w = cell
        dif[y:y + w, x:x + w], nrm[y:y + w, x:x + w] = d, n
    for pic, end in ((dif, "diffuse"), (nrm, "normal")):
        Image.fromarray(np.clip(pic, 0, 255).astype(np.uint8)).save("%s/textures/ppl_%s_%s.webp" % (OUT, group, end), quality=90, method=4)
    print("  painted", group, {c: q[2] for c, q in cells.items()})


def whole_area(q):
    v, f, _ = q[5]
    t = ga.triangles(f)[0]
    return float(np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum())


def edge_points(v, t):
    """Points every few mm along a garment's open edges."""
    e = np.sort(np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1)
    u, k = np.unique(e, axis=0, return_counts=True)
    u = u[k == 1]
    s = np.linspace(0, 1, 9)[:, None, None]
    return (v[u[:, 0]][None] * (1 - s) + v[u[:, 1]][None] * s).reshape(-1, 3)


def hash_(s):
    h = 7
    for ch in s:
        h = (h * 31 + ord(ch)) & 0xffffff
    return h


def dressed(i, data, body, base, a, kept):
    """Everything of one person: [(mesh name, v, tri, uv, normals, weights, material key)], and the skin's triangles."""
    p = data["people"][i]
    pieces, (sf, suv) = pickle.load(open(kept, "rb"))
    out = []
    head = np.clip((body.v[:, 1] - body.joint["neck_01"][1] + 0.05) / 0.05, 0, 1)
    keep = head * float(p.get("face_keep", 0.55))
    if p.get("arm_room"):   # D-217 the arms' own triangles stay, else drawings bend at the wrist's seam
        t = cloth_clip.along_arm(body.v, body)
        keep = np.where((t > 0.05) & (t < 1.12), 1.0, keep)
    v, f, uv = bc.reduce(body.v, sf, suv, int(p.get("skin_tris", 7000)), keep)
    near = bc.cKDTree(body.v).query(v)[1]
    t, l = ga.triangles(f)
    out.append(("body_" + i, v, t, tattoos.bigger_arms(uv[l]) if p.get("arm_room") else uv[l], body.n[near], body.w[near], "skin"))   # D-217
    v, t, uv, w = bc.eyes(p, body, base, a.mh)
    out.append(("Eyes", v, t, uv, ga.normals(v, t), w, "eyes"))
    top, hv, curls = [], None, None
    if p.get("hair") and data["hair"][p["hair"]["style"]].get("made"):   # D-217 curls, D-219 locks
        plain = bc.CastBodyLike(base, a.mh, p["body"]["sex"])
        curls = {"curls": hair_curls, "locks": hair_locks}[data["hair"][p["hair"]["style"]]["made"]].build({**data["hair"][p["hair"]["style"]], **p["hair"]}, body, plain.v, ct.landmarks(plain.v, plain.at))
        top.append(curls[:4])
        hv = curls[0]
    elif p.get("hair"):
        top.append(bc.hair(p["hair"], body, data, base, a.packs))
        hv = top[0][0]
    if p.get("beard"):
        top.append(bc.beard(p["beard"], body, base, a.mh))
    if top:
        v = np.vstack([q[0] for q in top])
        t = np.vstack([q[1] + o for q, o in zip(top, np.cumsum([0] + [len(q[0]) for q in top]))])
        out.append(("hair_top", v, t, np.vstack([q[2] for q in top]), curls[4] if curls and len(top) == 1 else bc.hair_normals(v, t, body), np.vstack([q[3] for q in top]), "hair"))
    vs, ts, us, ns, ws, o = [], [], [], [], [], 0
    cells = data["cells"][p["atlas"]]
    for c, v, f, uv, w, _ in pieces:
        t, l = ga.triangles(f)
        n = ga.normals(v, t)
        _, inv = np.unique(v.round(5), axis=0, return_inverse=True)
        s = np.zeros((inv.max() + 1, 3))
        np.add.at(s, inv.reshape(-1), n)
        vs.append(v); ts.append(t + o); ns.append(s[inv.reshape(-1)]); ws.append(w)
        us.append(bc.cell_uv(uv[l], cells[c], 2048, data["garments"][data["cloth"][c]["garment"]].get("wrap_u", 1)))
        o += len(v)
    out.append(("cloth_" + p["atlas"], np.vstack(vs), np.vstack(ts), np.vstack(us), np.vstack(ns), np.vstack(ws), "cloth"))
    if p.get("gear"):
        body.base, body.eye = base, base.joint(body.full, "head") * 0 + body.full[sorted(base.groups["joint-l-eye"])].mean(0)
        fig = gear_kit.Figure(body, pieces, hv)
        for name, items in (("Gear", [e for e in p["gear"] if not e.get("opt")]), ("GearOpt", [e for e in p["gear"] if e.get("opt")])):
            if items:   # GearOpt: a hat or glasses PeopleLook may leave at home
                v, t, u, w = cast_gear.make(items, fig)
                out.append((name, v, t, u, ga.normals(v, t), w, "gear"))
    lift = max(0.0, -min(q[1][:, 1].min() for q in pieces))
    return out, lift


def hair_file(atlas):
    return {"hair_ppl": "ppl_hair_diffuse.webp", "hair_curls": "ppl_curls_diffuse.webp", "hair_locks": "ppl_locks_diffuse.webp"}.get(atlas, "cast_%s_diffuse.png" % atlas)


def write(i, data, body, base, a, kept):
    p = data["people"][i]
    parts, lift = dressed(i, data, body, base, a, kept)
    rest = body.rest.copy()
    rest[1:, 1, 3] += lift
    g = Gltf(body.bones, body.parent, rest)
    style = data["hair"][p["hair"]["style"]]["atlas"] if p.get("hair") else "hair_men"
    skin = ("ppl_skin_%s.webp" if p["skin"] in data["own_skins"] else "cast_skin_%s_diffuse.png") % p["skin"]
    mats = {"skin": lambda: g.material("skin", "textures/" + skin, rough=0.6),
            "eyes": lambda: g.material("eyes", "textures/cast_eyes_diffuse.png", rough=0.2),
            "hair": lambda: g.material("hair", "textures/" + hair_file(style), rough=0.6, cut=True),
            "cloth": lambda: g.material("ppl_" + p["atlas"], "textures/ppl_%s_diffuse.webp" % p["atlas"], "textures/ppl_%s_normal.webp" % p["atlas"]),
            "gear": lambda: g.material("gear", "textures/ppl_gear_diffuse.jpg", rough=0.8)}
    n = 0
    top, bare = 0.0, 0.0
    for name, v, t, uv, nn, w, m in parts:
        n += g.mesh(name, v + [0, lift, 0], t, uv, nn, w, mats[m]())[1]
        if m != "hair":
            top = max(top, v[:, 1].max() + lift)
            if name != "GearOpt":
                bare = max(bare, v[:, 1].max() + lift)
    g.save("%s/%s.gltf" % (OUT, i))
    print("%s: %d triangles, %d surfaces, %.2f m (%s)" % (i, n, len(parts), top, " ".join("%s %d" % (q[0], len(q[2])) for q in parts)))
    return round(float(top), 3), skin, round(float(bare), 3) if any(q[0] == "GearOpt" for q in parts) else 0


def vary(i, p, data, bare):
    """What PeopleLook may change on this body: "vary" of people.json, with places in the atlas and file names."""
    v = p.get("vary")
    if not v:
        return {}
    out = {k: v[k] for k in ("hair",) if k in v}
    if v.get("turns"):
        x, y, w = data["cells"][p["atlas"]][p["wears"][v["garment"]]["cloth"]]
        out["rect"] = [round(q / 2048, 4) for q in (x, y, x + w, y + w)]
        out["turns"] = v["turns"]
    if v.get("skins"):
        out["skins"] = [("ppl_skin_%s.webp" if s in data["own_skins"] else "cast_skin_%s_diffuse.png") % s for s in v["skins"]]
    if bare:
        out["height_bare"] = bare
    return out


def entry(i, p, height, skin, like, data, bare):
    """The model's entry in character_models.json: a survivor's, with this person's files and colours."""
    e = json.loads(json.dumps(like))
    e["note"] = p.get("since", "D-216") + " " + p["who"] + ". MakeHuman person built by tools/characters/build_people.py from people.json."
    e["path"] = "res://assets/characters/cast/%s.gltf" % i
    e["skin_texture"] = "res://assets/characters/cast/textures/" + skin
    e["cloth_detail"] = [{"tex_re": "ppl_%s_diffuse" % p["atlas"], "a": p.get("fabric", "stretch_poplin"), "b": "fabric_leather_02",
                          "b_rect": [0.0, round(1 - SHOE_STRIP / 2048, 4), 1.0, 1.0], "tile": 12.0, "albedo_detail": 0.15}]
    e["parts"] = [{"from": e["path"], "mesh_re": "^hair_", "tint": p.get("hair_color", [0.1, 0.07, 0.05])}]
    if not p.get("hair") and not p.get("beard"):
        e.pop("parts")
    e["height_m"] = height
    v = vary(i, p, data, bare)
    if v:
        e["vary"] = v
    return e


def models(entries):
    """Puts the entries into character_models.json as text: replaces ours, adds new ones after survivor_shaun's."""
    s = open(MODELS, encoding="utf-8").read()
    dec = json.JSONDecoder()
    for i, e in entries.items():
        text = json.dumps(e, ensure_ascii=False)
        m = re.search(r'^(\t+)"%s":\s*' % re.escape(i), s, re.M)
        if m:
            _, end = dec.raw_decode(s, m.end())
            s = s[:m.end()] + text + s[end:]
        else:
            m = re.search(r'^(\t+)"survivor_shaun":\s*', s, re.M)
            _, end = dec.raw_decode(s, m.end())
            s = s[:end] + ",\n" + m.group(1) + '"%s": ' % i + text + s[end:]
    json.loads(s)
    open(MODELS, "w", encoding="utf-8", newline="").write(s)


def preview(i, parts, folder):
    """A flat-shaded front / side / head picture, to judge a fit without the game."""
    import uv_raster
    col = {}
    pics = {}
    for name, v, t, uv, nn, w, m in parts:
        col[m] = 1
    views = []
    for turn, zoom, look in ((0, 1.0, None), (-0.9, 1.0, None), (3.14159, 1.0, None), (-0.35, 4.6, "head")):
        big, pic, dep = (560, 300), None, None
        cz = max(q[1][:, 1].max() for q in parts)
        cy = cz - 0.17 if look else cz / 2
        s = 560 / (cz * 1.04) * zoom
        xy, val, z = [], [], []
        for name, v, t, uv, nn, w, m in parts:
            c, sn = np.cos(turn), np.sin(turn)
            q = np.stack([v[:, 0] * c + v[:, 2] * sn, v[:, 1], -v[:, 0] * sn + v[:, 2] * c], 1)
            xy.append(np.stack([150 + q[t][..., 0] * s, 280 - (q[t][..., 1] - cy) * s], -1))
            z.append(q[t][..., 2])
            n2 = nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9)
            n2 = np.stack([n2[:, 0] * c + n2[:, 2] * sn, n2[:, 1], -n2[:, 0] * sn + n2[:, 2] * c], 1)
            shade = np.abs(n2 @ np.array([0.35, 0.55, 0.75])) * 0.75 + 0.3
            f = pics.setdefault(m, np.asarray(Image.open(TEX[m]).convert("RGBA").resize((1024, 1024))).astype(np.float32))
            val.append(np.concatenate([uv, np.repeat(shade[t][..., None], 1, -1), np.full(uv.shape[:2] + (1,), list(TEX).index(m), float)], -1))
        p, on = uv_raster.draw(np.vstack(xy), np.vstack(val), big, np.vstack(z))
        im = np.full(big + (3,), 150, np.float32)
        for k, m in enumerate(TEX):
            s_ = on & (np.round(p[..., 3]) == k)
            if s_.any():
                tex = pics[m]
                c = tex[np.clip(((1 - p[s_][:, 1]) * 1024).astype(int), 0, 1023), np.clip((p[s_][:, 0] * 1024).astype(int), 0, 1023)][:, :3]
                if m == "hair":
                    c = c * TINT[None] * 3.2
                im[s_] = c * p[s_][:, 2:3]
        views.append(np.clip(im, 0, 255).astype(np.uint8))
    os.makedirs(folder, exist_ok=True)
    Image.fromarray(np.hstack(views)).save("%s/%s.png" % (folder, i))


TEX, TINT = {}, np.ones(3)


def main():
    global TINT
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--ext", required=True)
    ap.add_argument("--steps", default="fit,atlas,skin,write,models")
    ap.add_argument("--cache", default="/tmp/people_cache")
    ap.add_argument("--preview", default="")
    ap.add_argument("--resume", type=float, default=0, help="skip fits newer than this time (after a crash)")
    a = ap.parse_args()
    a.mh, a.packs = a.ext + "/makehuman/makehuman/data", a.ext + "/data"
    cast_body.EXTRA = a.ext + "/mpfb2/src/mpfb/data/targets/"
    os.makedirs(a.cache, exist_ok=True)
    data = load(a.packs)
    base = mh_body.Base(a.mh, a.ext + "/mpfb2/src/mpfb/data/rigs/standard/rig.game_engine.json")
    poses = json.load(open(os.path.join(HERE, "poses.json")))
    ids = [i for q in a.ids for i in data["people"] if i == q or data["people"][i]["atlas"] == q] or list(data["people"])
    steps = a.steps.split(",")
    kept = lambda i: os.path.join(a.cache, i + ".pkl")
    made = {}

    def bodies(i):
        if i not in made:
            made[i] = CastBody(base, a.mh, data["people"][i]["body"], poses)
        return made[i]
    if "fit" in steps:
        for i in ids:
            print(i, flush=True)
            if os.path.exists(kept(i)) and a.resume and os.path.getmtime(kept(i)) > a.resume:
                continue
            pieces, s = bc.dress(bodies(i), data["people"][i]["wears"], data, a.packs, float(data["people"][i].get("keep_skin_m", 0)))
            pickle.dump(([(p.cloth, p.v, p.faces, p.uv, p.w, p.whole) for p in pieces], (s.faces, s.uv)), open(kept(i), "wb"))
    groups = sorted({data["people"][i]["atlas"] for i in ids})
    data["cells"] = {g: pack(data, g) for g in groups}
    if "atlas" in steps:
        for g in groups:
            paint(data, g, a, base, bodies, kept, data["cells"][g])
    if "skin" in steps:
        gear_kit.picture(OUT + "/textures/ppl_gear_diffuse.jpg", OUT + "/textures/ppl_gear_gloss.jpg")
        plain = {}
        for name, s in data["own_skins"].items():
            if name not in {data["people"][i]["skin"] for i in ids}:
                continue
            full = plain[s["sex"]] = plain.get(s["sex"]) or bc.CastBodyLike(base, a.mh, s["sex"])
            tmp = a.cache + "/skin.png"
            ct.skin(os.path.join(a.packs, "skins", s["from"]), tmp, s, full.v[full.tri], full.uv[full.loops], ct.landmarks(full.v, full.at))
            if s.get("ink"):   # D-217 tattoos, and finer arms
                tattoos.paint(tmp, tmp, s, full.v[full.tri], full.uv[full.loops], full.at)
            Image.open(tmp).save("%s/textures/ppl_skin_%s.webp" % (OUT, name), quality=90, method=4)
            print("  skin", name)
        used = {data["hair"][data["people"][i]["hair"]["style"]]["atlas"] for i in ids if data["people"][i].get("hair")}
        if "hair_curls" in used:
            hair_curls.curls_picture(OUT + "/textures/ppl_curls_diffuse.webp")
        if "hair_locks" in used:
            hair_locks.locks_picture(OUT + "/textures/ppl_locks_diffuse.webp")
        if "hair_ppl" in used:
            ct.hair_picture(a.cache + "/hair.png", a.packs, [h for h in data["own_hair"].values() if "cell" in h], bc.BEARD_CELL)
            Image.open(a.cache + "/hair.png").save(OUT + "/textures/ppl_hair_diffuse.webp", quality=88, alpha_quality=95, method=4, exact=True)
    if "write" in steps:
        done = {}
        like = json.load(open(MODELS))["models"]["survivor_matt"]
        for i in ids:
            h, skin, bare = write(i, data, bodies(i), base, a, kept(i))
            done[i] = entry(i, data["people"][i], h, skin, like, data, bare)
            if a.preview:
                p = data["people"][i]
                T = OUT + "/textures/"
                TEX.clear()
                atlas = data["hair"][p["hair"]["style"]]["atlas"] if p.get("hair") else "hair_men"
                TEX.update({"skin": T + skin, "eyes": T + "cast_eyes_diffuse.png", "hair": T + hair_file(atlas),
                            "cloth": T + "ppl_%s_diffuse.webp" % p["atlas"], "gear": T + "ppl_gear_diffuse.jpg"})
                TINT = np.array(p.get("hair_color", [0.1, 0.07, 0.05])) ** 0.6
                preview(i, dressed(i, data, bodies(i), base, a, kept(i))[0], a.preview)
        if "models" in steps:
            models(done)


if __name__ == "__main__":
    main()
