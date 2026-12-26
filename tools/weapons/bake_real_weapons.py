# bake_real_weapons — D-127: turns the downloaded Sketchfab weapon models into game-ready .glb files, one per weapon
# ID, so a re-download or re-tune is just a re-run. Reads tools/weapons/real_weapons.json; for each weapon it bakes the
# node transforms, drops display extras, merges primitives by material, re-frames the model (grip at the origin,
# muzzle / blade toward -Z, up +Y), scales it to its real length in metres and shrinks its textures to tex_px (JPEG,
# PNG where the colour has cut-out alpha). Writes assets/weapons/real/<id>.glb and prints triangles + size.
# D-213: pieces named in data/weapons/gun_parts.json get their own bone so first person can move them (slide, bolt,
# magazine ...); "made" in real_weapons.json adds shells and dark fillings (made_pieces.py). Look, box and draw calls stay.
# Usage: python3 bake_real_weapons.py <unzipped models dir> <project dir> [weapon ids] | --pieces <weapon ids>
# Depends on: numpy, Pillow, gltf_flatten.py, made_pieces.py, data/weapons/gun_parts.json.
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

import gltf_flatten as gf
import made_pieces as mp


def frame(cfg):
    if "bore" in cfg:
        f = np.subtract(cfg["bore"][1], cfg["bore"][0]).astype(float)
    else:
        f = np.array(cfg["forward"], dtype=float)
    f /= np.linalg.norm(f)
    u = np.array(cfg["up"], dtype=float)
    u -= f * u.dot(f)
    u /= np.linalg.norm(u)
    return np.array([np.cross(f, u), u, -f]), f  # rows: +X side, +Y up, +Z back


def texture(folder, g, tex_index, px, alpha, paint=None, kind="base"):
    img = g["images"][g["textures"][tex_index]["source"]]
    im = Image.open(os.path.join(folder, img["uri"]))
    im.thumbnail((px, px), Image.LANCZOS)
    if paint:  # D-213 plain colour patches on unused texture space
        im = mp.paint(im.convert("RGBA" if alpha else "RGB"), paint, kind)
    buf = io.BytesIO()
    if alpha:
        im.convert("RGBA").save(buf, "PNG", optimize=True)
        return buf.getvalue(), "image/png"
    im.convert("RGB").save(buf, "JPEG", quality=92)
    return buf.getvalue(), "image/jpeg"


# Every primitive of the original in gun space (metres, grip at the origin, muzzle -Z), without the dropped extras.
def pieces(folder, cfg):
    g, bins = gf.load(folder)
    mats = g.get("materials", [])
    drop = set(cfg.get("drop_materials", []))
    rot, f = frame(cfg)
    prims = []
    for i, p in enumerate(gf.primitives(g, bins)):
        if p["material"] >= 0 and mats[p["material"]].get("name") in drop:
            continue
        tri = p["idx"].reshape(-1, 3)
        if "keep" in cfg:
            ax, lo, hi = cfg["keep"]
            c = p["pos"][tri][:, :, ax].mean(1)
            tri = tri[(c >= lo) & (c <= hi)]
        if len(tri):
            prims.append((i, p, tri))
    along = np.concatenate([p["pos"][np.unique(t)] for _, p, t in prims]) @ f
    k = cfg["length_m"] / (along.max() - along.min())
    grip = np.array(cfg["grip"], dtype=float)
    out = []
    for i, p, tri in prims:
        n = p["nrm"] if p["nrm"] is not None else np.tile([0.0, 1.0, 0.0], (len(p["pos"]), 1))
        out.append({"i": i, "pos": ((p["pos"] - grip) @ rot.T) * k, "nrm": n @ rot.T, "tri": tri, "material": p["material"],
                    "uv": p["uv"] if p["uv"] is not None else np.zeros((len(p["pos"]), 2))})
    return g, out


# D-213: `parts` (gun_parts.json) names the pieces that move; their vertices get that part's bone (1, 2, ...), the
# rest bone 0. Bones only move in first person (GunParts); without a skeleton the mesh draws exactly as merged.
def bake(folder, cfg, parts):
    g, prims = pieces(folder, cfg)
    bone_of, shift = {}, {}
    for b, part in enumerate(parts.values()):
        for ref in part["from"]:
            bone_of[ref] = b + 1
        shift.update(part.get("shift", {}))
    groups, seen = {}, set()

    def add(mat, pos, nrm, uv, tri, bone):
        used, inv = np.unique(tri.ravel(), return_inverse=True)
        groups.setdefault(mat, []).append((pos[used], nrm[used], uv[used], inv.ravel(), np.full(len(used), bone)))

    for p in prims:
        whole = str(p["i"])
        if whole in bone_of or not any(r.startswith(whole + ".") for r in bone_of):
            seen.add(whole)
            add(p["material"], p["pos"], p["nrm"], p["uv"], p["tri"], bone_of.get(whole, 0))
            continue
        ids = gf.loose_pieces(p["pos"], p["tri"])
        bones = np.zeros(ids.max() + 1, int)
        for n in range(len(bones)):
            ref = "%s.%d" % (whole, n)
            bones[n] = bone_of.get(ref, 0)
            seen.add(ref)
            if ref in shift:
                p["pos"][np.unique(p["tri"][ids == n])] += shift[ref]
        for b in np.unique(bones):
            add(p["material"], p["pos"], p["nrm"], p["uv"], p["tri"][bones[ids] == b], b)
    missing = [r for r in bone_of if r not in seen and not r.startswith("made:")]
    if missing:
        raise SystemExit("no such piece: %s" % missing)
    paint = {}
    made = cfg.get("made", {})
    if made:  # shells, a bolt plate, dark fillings behind openings: drawn with the gun's own material
        mat = cfg.get("made_material", max(groups, key=lambda m: sum(len(q[3]) for q in groups[m])))
        px, spot = mp.free_spots(np.concatenate([q[2][q[3]] for q in groups[mat]]), len(mp.PAINT))
        paint[mat] = (px, spot)
        for name, shape in made.items():
            pos, nrm, col, tri = mp.build(shape)
            add(mat, pos, nrm, np.array([spot[c] for c in col]), tri, bone_of.get("made:" + name, 0))
    out = []
    for mi, qs in groups.items():
        base = np.cumsum([0] + [len(q[0]) for q in qs])
        out.append((mi, *[np.concatenate([q[j] for q in qs]).astype(np.float32) for j in range(3)],
                    np.concatenate([q[3] + b for q, b in zip(qs, base)]).astype(np.uint32),
                    np.concatenate([q[4] for q in qs])))
    return g, out, paint


def write_glb(path, folder, g, prims, px, name, paint):
    blob = bytearray()
    views, accs, images, textures, materials, gprims = [], [], [], [], [], []

    def add_view(data, target=None):
        while len(blob) % 4:
            blob.append(0)
        v = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)}
        if target:
            v["target"] = target
        blob.extend(data)
        views.append(v)
        return len(views) - 1

    def add_acc(arr, typ, comp, target, minmax=False):
        a = {"bufferView": add_view(arr.tobytes(), target), "componentType": comp, "count": len(arr), "type": typ}
        if minmax:
            a["min"] = arr.min(0).tolist()
            a["max"] = arr.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    tex_cache = {}

    def add_tex(src_index, alpha, mi, kind):
        key = (src_index, alpha)
        if key not in tex_cache:
            data, mime = texture(folder, g, src_index, px, alpha, paint.get(mi), kind)
            images.append({"bufferView": add_view(data), "mimeType": mime})
            textures.append({"source": len(images) - 1, "sampler": 0})
            tex_cache[key] = len(textures) - 1
        return tex_cache[key]

    mat_map = {}
    skinned = any(p[5].any() for p in prims)
    for mi, pos, nrm, uv, idx, bone in prims:
        if mi not in mat_map and mi >= 0:
            m = g["materials"][mi]
            pbr = m.get("pbrMetallicRoughness", {})
            alpha = m.get("alphaMode", "OPAQUE") != "OPAQUE"
            nm = {"name": m.get("name", "mat%d" % mi), "doubleSided": bool(m.get("doubleSided", False)),
                  "pbrMetallicRoughness": {k: pbr[k] for k in ("baseColorFactor", "metallicFactor", "roughnessFactor") if k in pbr}}
            if alpha:
                nm["alphaMode"] = m["alphaMode"]
                if "alphaCutoff" in m:
                    nm["alphaCutoff"] = m["alphaCutoff"]
            if "baseColorTexture" in pbr:
                nm["pbrMetallicRoughness"]["baseColorTexture"] = {"index": add_tex(pbr["baseColorTexture"]["index"], alpha, mi, "base")}
            if "metallicRoughnessTexture" in pbr:
                nm["pbrMetallicRoughness"]["metallicRoughnessTexture"] = {"index": add_tex(pbr["metallicRoughnessTexture"]["index"], False, mi, "mr")}
            if "normalTexture" in m:
                nt = {"index": add_tex(m["normalTexture"]["index"], False, mi, "normal")}
                if "scale" in m["normalTexture"]:
                    nt["scale"] = m["normalTexture"]["scale"]
                nm["normalTexture"] = nt
            materials.append(nm)
            mat_map[mi] = len(materials) - 1
        gp = {"attributes": {"POSITION": add_acc(pos, "VEC3", 5126, 34962, True),
                             "NORMAL": add_acc(nrm, "VEC3", 5126, 34962),
                             "TEXCOORD_0": add_acc(uv, "VEC2", 5126, 34962)},
              "indices": add_acc(idx, "SCALAR", 5125, 34963), "mode": 4}
        if skinned:
            j = np.zeros((len(bone), 4), np.uint8)
            j[:, 0] = bone
            # the rest place (y, z): shaders/weapon_wear.gdshader keeps its marks on a part that moves
            gp["attributes"]["TEXCOORD_1"] = add_acc(pos[:, 1:3].copy(), "VEC2", 5126, 34962)
            gp["attributes"]["JOINTS_0"] = add_acc(j, "VEC4", 5121, 34962)
            gp["attributes"]["WEIGHTS_0"] = add_acc(np.tile(np.float32([1, 0, 0, 0]), (len(bone), 1)), "VEC4", 5126, 34962)
        if mi >= 0:
            gp["material"] = mat_map[mi]
        gprims.append(gp)
    while len(blob) % 4:
        blob.append(0)
    doc = {"asset": {"version": "2.0", "generator": "Bonk's Bunker bake_real_weapons.py"},
           "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}],
           "meshes": [{"name": name, "primitives": gprims}], "materials": materials, "textures": textures,
           "images": images, "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
           "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
        fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        fh.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def main():
    models, project = sys.argv[1], sys.argv[2]
    with open(os.path.join(project, "tools/weapons/real_weapons.json"), encoding="utf-8") as fh:
        conf = json.load(fh)
    with open(os.path.join(project, "data/weapons/gun_parts.json"), encoding="utf-8") as fh:
        moving = json.load(fh)["weapons"]
    if "--pieces" in sys.argv:  # list the loose pieces of these weapons (cm) to write gun_parts.json from
        for wid in sys.argv[sys.argv.index("--pieces") + 1:]:
            for p in pieces(os.path.join(models, conf["weapons"][wid]["src"]), conf["weapons"][wid])[1]:
                ids = gf.loose_pieces(p["pos"], p["tri"])
                for n in range(ids.max() + 1):
                    v = p["pos"][p["tri"][ids == n]].reshape(-1, 3) * 100
                    print("%s %d.%d %d tris %s .. %s" % (wid, p["i"], n, len(v) // 3, v.min(0).round(1), v.max(0).round(1)))
        return
    only = sys.argv[3:]
    out_dir = os.path.join(project, "assets/weapons/real")
    os.makedirs(out_dir, exist_ok=True)
    for wid, cfg in conf["weapons"].items():
        if only and wid not in only:
            continue
        folder = os.path.join(models, cfg["src"])
        g, prims, paint = bake(folder, cfg, moving.get(wid, {}).get("parts", {}))
        path = os.path.join(out_dir, wid + ".glb")
        write_glb(path, folder, g, prims, int(conf.get("tex_px", 1024)), wid, paint)
        allp = np.concatenate([p[1] for p in prims])
        tris = sum(len(p[4]) // 3 for p in prims)
        print("%-14s %6d tris  box %s .. %s  %.1f MB" % (wid, tris, allp.min(0).round(4), allp.max(0).round(4),
                                                       os.path.getsize(path) / 1e6))


if __name__ == "__main__":
    main()
