# bake_real_weapons — D-127: turns the downloaded Sketchfab weapon models into game-ready .glb files, one per weapon
# ID, so a re-download or re-tune is just a re-run. Reads tools/weapons/real_weapons.json; for each weapon it bakes the
# node transforms, drops display extras, merges primitives by material, re-frames the model (grip at the origin,
# muzzle / blade toward -Z, up +Y), scales it to its real length in metres and shrinks its textures to tex_px (JPEG,
# PNG where the colour has cut-out alpha). Writes assets/weapons/real/<id>.glb and prints triangles + size.
# Usage: python3 bake_real_weapons.py <unzipped models dir> <project dir>
# Depends on: numpy, Pillow, gltf_flatten.py.
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

import gltf_flatten as gf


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


def texture(folder, g, tex_index, px, alpha):
    img = g["images"][g["textures"][tex_index]["source"]]
    im = Image.open(os.path.join(folder, img["uri"]))
    im.thumbnail((px, px), Image.LANCZOS)
    buf = io.BytesIO()
    if alpha:
        im.convert("RGBA").save(buf, "PNG", optimize=True)
        return buf.getvalue(), "image/png"
    im.convert("RGB").save(buf, "JPEG", quality=92)
    return buf.getvalue(), "image/jpeg"


def bake(folder, cfg, px):
    g, bins = gf.load(folder)
    mats = g.get("materials", [])
    drop = set(cfg.get("drop_materials", []))
    rot, f = frame(cfg)
    groups = {}
    for p in gf.primitives(g, bins):
        if p["material"] >= 0 and mats[p["material"]].get("name") in drop:
            continue
        tri = p["idx"].reshape(-1, 3)
        if "keep" in cfg:
            ax, lo, hi = cfg["keep"]
            c = p["pos"][tri][:, :, ax].mean(1)
            tri = tri[(c >= lo) & (c <= hi)]
        if len(tri) == 0:
            continue
        used, inv = np.unique(tri.ravel(), return_inverse=True)
        part = {"pos": p["pos"][used], "nrm": p["nrm"][used] if p["nrm"] is not None else None,
                "uv": p["uv"][used] if p["uv"] is not None else None, "idx": inv.astype(np.uint32)}
        groups.setdefault(p["material"], []).append(part)
    allpos = np.concatenate([q["pos"] for parts in groups.values() for q in parts])
    along = allpos @ f
    k = cfg["length_m"] / (along.max() - along.min())
    grip = np.array(cfg["grip"], dtype=float)
    out = []
    for mi, parts in groups.items():
        pos, nrm, uv, idx, base = [], [], [], [], 0
        for q in parts:
            pos.append(((q["pos"] - grip) @ rot.T) * k)
            n = q["nrm"] if q["nrm"] is not None else np.tile([0.0, 1.0, 0.0], (len(q["pos"]), 1))
            nrm.append(n @ rot.T)
            uv.append(q["uv"] if q["uv"] is not None else np.zeros((len(q["pos"]), 2)))
            idx.append(q["idx"] + base)
            base += len(q["pos"])
        out.append((mi, np.concatenate(pos).astype(np.float32), np.concatenate(nrm).astype(np.float32),
                    np.concatenate(uv).astype(np.float32), np.concatenate(idx).astype(np.uint32)))
    return g, out, px


def write_glb(path, folder, g, prims, px, name):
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

    def add_tex(src_index, alpha):
        key = (src_index, alpha)
        if key not in tex_cache:
            data, mime = texture(folder, g, src_index, px, alpha)
            images.append({"bufferView": add_view(data), "mimeType": mime})
            textures.append({"source": len(images) - 1, "sampler": 0})
            tex_cache[key] = len(textures) - 1
        return tex_cache[key]

    mat_map = {}
    for mi, pos, nrm, uv, idx in prims:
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
                nm["pbrMetallicRoughness"]["baseColorTexture"] = {"index": add_tex(pbr["baseColorTexture"]["index"], alpha)}
            if "metallicRoughnessTexture" in pbr:
                nm["pbrMetallicRoughness"]["metallicRoughnessTexture"] = {"index": add_tex(pbr["metallicRoughnessTexture"]["index"], False)}
            if "normalTexture" in m:
                nt = {"index": add_tex(m["normalTexture"]["index"], False)}
                if "scale" in m["normalTexture"]:
                    nt["scale"] = m["normalTexture"]["scale"]
                nm["normalTexture"] = nt
            materials.append(nm)
            mat_map[mi] = len(materials) - 1
        gp = {"attributes": {"POSITION": add_acc(pos, "VEC3", 5126, 34962, True),
                             "NORMAL": add_acc(nrm, "VEC3", 5126, 34962),
                             "TEXCOORD_0": add_acc(uv, "VEC2", 5126, 34962)},
              "indices": add_acc(idx, "SCALAR", 5125, 34963), "mode": 4}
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
    out_dir = os.path.join(project, "assets/weapons/real")
    os.makedirs(out_dir, exist_ok=True)
    for wid, cfg in conf["weapons"].items():
        folder = os.path.join(models, cfg["src"])
        g, prims, px = bake(folder, cfg, int(conf.get("tex_px", 1024)))
        path = os.path.join(out_dir, wid + ".glb")
        write_glb(path, folder, g, prims, px, wid)
        allp = np.concatenate([p[1] for p in prims])
        tris = sum(len(p[4]) // 3 for p in prims)
        print("%-14s %6d tris  box %s .. %s  %.1f MB" % (wid, tris, allp.min(0).round(3), allp.max(0).round(3),
                                                       os.path.getsize(path) / 1e6))


if __name__ == "__main__":
    main()
