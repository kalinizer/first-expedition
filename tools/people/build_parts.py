#!/usr/bin/env python3
"""Builds assets/people/parts.bin and parts.json: one base bust, the shapes that make it anybody, and a library of hair, brows and clothes.
Run it after changing hair.py, clothes.py or the lists below:  ../devtools/py/bin/python tools/people/build_parts.py
Every part is fastened to points of the base head, so a new part fits every face and moves with every mood without being fitted by hand."""
import json, os, struct, sys, time
import numpy as np
import base, face, hair, clothes
from mesh import Part

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
BODY = 13380                                   # points of the body itself; what follows are helpers

# The look of this game's people, baked into everybody: the eyes open wider, the nose finer, the jaw cleaner than a scan of a real head.
STYLE = [("eyes/{lr}-eye-scale-incr", 1.15), ("eyes/{lr}-eye-height2-incr", .38), ("eyes/{lr}-eye-height1-incr", .25), ("eyes/{lr}-eye-height3-incr", .25), ("nose/nose-scale-horiz-decr", .35),
         ("nose/nose-volume-decr", .25), ("chin/chin-width-decr", .45), ("chin/chin-bones-decr", .35), ("head/head-fat-decr", .55), ("cheek/{lr}-cheek-volume-decr", .30), ("head/head-scale-horiz-decr", .25), ("mouth/mouth-scale-horiz-decr", .15), ("mouth/mouth-angles-up", .35), ("mouth/mouth-scale-depth-decr", .55), ("mouth/mouth-trans-backward", .45), ("chin/chin-prominent-incr", .30), ("head/head-scale-vert-incr", .10), ("neck/neck-scale-horiz-decr", .55), ("neck/neck-scale-depth-decr", .25)]

RACES, SEXES = ["african", "asian", "caucasian"], ["female", "male"]
PAIRS = {                                       # name in the game: (file when below nothing, file when above)
 "long": ("head/head-scale-vert-decr", "head/head-scale-vert-incr"), "wide": ("head/head-scale-horiz-decr", "head/head-scale-horiz-incr"),
 "jaw": ("chin/chin-bones-decr", "chin/chin-bones-incr"), "chin_wide": ("chin/chin-width-decr", "chin/chin-width-incr"), "chin": ("chin/chin-height-decr", "chin/chin-height-incr"),
 "chin_out": ("chin/chin-prominent-decr", "chin/chin-prominent-incr"), "cheek": ("cheek/{lr}-cheek-bones-decr", "cheek/{lr}-cheek-bones-incr"),
 "cheek_full": ("cheek/{lr}-cheek-volume-decr", "cheek/{lr}-cheek-volume-incr"), "nose": ("nose/nose-scale-vert-decr", "nose/nose-scale-vert-incr"),
 "nose_wide": ("nose/nose-scale-horiz-decr", "nose/nose-scale-horiz-incr"), "nose_out": ("nose/nose-scale-depth-decr", "nose/nose-scale-depth-incr"),
 "nose_hump": ("nose/nose-hump-decr", "nose/nose-hump-incr"), "nose_tip": ("nose/nose-point-down", "nose/nose-point-up"),
 "mouth": ("mouth/mouth-scale-horiz-decr", "mouth/mouth-scale-horiz-incr"), "lips": ("mouth/mouth-scale-vert-decr", "mouth/mouth-scale-vert-incr"), "mouth_high": ("mouth/mouth-trans-down", "mouth/mouth-trans-up"),
 "eyes": ("eyes/{lr}-eye-scale-decr", "eyes/{lr}-eye-scale-incr"), "eyes_open": ("eyes/{lr}-eye-height2-decr", "eyes/{lr}-eye-height2-incr"), "gap": ("eyes/{lr}-eye-trans-in", "eyes/{lr}-eye-trans-out"),
 "tilt": ("eyes/{lr}-eye-corner2-down", "eyes/{lr}-eye-corner2-up"), "fold": ("eyes/{lr}-eye-epicanthus-out", "eyes/{lr}-eye-epicanthus-in"), "bags": ("eyes/{lr}-eye-bag-decr", "eyes/{lr}-eye-bag-incr"),
 "brow": ("eyebrows/eyebrows-trans-down", "eyebrows/eyebrows-trans-up"), "brow_tilt": ("eyebrows/eyebrows-angle-down", "eyebrows/eyebrows-angle-up"),
 "fore": ("forehead/forehead-scale-vert-decr", "forehead/forehead-scale-vert-incr"), "ears": ("ears/{lr}-ear-scale-decr", "ears/{lr}-ear-scale-incr"), "ears_out": ("ears/{lr}-ear-wing-decr", "ears/{lr}-ear-wing-incr"),
 "neck": ("neck/neck-scale-horiz-decr", "neck/neck-scale-horiz-incr")}
ONES = {"oval": "head/head-oval", "round": "head/head-round", "square": "head/head-square", "heart": "head/head-invertedtriangular", "box": "head/head-rectangular", "diamond": "head/head-diamond", "chin_point": "chin/chin-triangle",
        "ears_pointed": "ears/{lr}-ear-shape-pointed"}
MUSCLES = ["eye-left-closure", "eye-right-closure", "eye-{side}-opened-up", "eye-{side}-slit", "eyebrows-{side}-down", "eyebrows-{side}-extern-up", "eyebrows-{side}-inner-up", "eyebrows-{side}-up",
           "mouth-compression", "mouth-corner-puller", "mouth-depression", "mouth-depression-retraction", "mouth-elevation", "mouth-open", "mouth-parling", "mouth-part-later", "mouth-retraction",
           "mouth-upward-retraction", "nose-compression", "nose-{side}-elevation", "neck-platysma"]


def both(name, n):
    if "{lr}" in name: return base.target(name.replace("{lr}", "l"), n) + base.target(name.replace("{lr}", "r"), n)
    return base.target(name, n)


def shapes(n):
    out = {}
    for r in RACES:
        for s in SEXES:
            for a in ("young", "old"): out[f"{r}/{s}/{a}"] = base.target(f"macrodetails/{r}-{s}-{a}", n)
    for s in SEXES:
        for a in ("young", "old"):
            for m in ("average", "max"):
                for w in ("min", "average", "max"): out[f"{s}/{a}/{m}/{w}"] = base.target(f"macrodetails/universal-{s}-{a}-{m}muscle-{w}weight", n)
    for k, (lo, hi) in PAIRS.items(): out[k + "-"], out[k + "+"] = both(lo, n), both(hi, n)
    for k, f in ONES.items(): out[k] = both(f, n)
    for m in MUSCLES:                           # the three peoples' versions differ by hairs; one middle version is enough
        sides = [m.replace("{side}", x) for x in ("left", "right")] if "{side}" in m else [m]
        out["m:" + m.replace("-{side}", "")] = sum(base.target(f"expression/units/{r}/{x}", n) for r in RACES for x in sides) / 3
    return out


def main():
    t0 = time.time()
    points, quads = base.load(); n = len(points)
    points = points + sum(both(f, n) * w for f, w in STYLE)
    all_ = shapes(n)
    common = sum(all_[f"{r}/{s}/young"] for r in RACES for s in SEXES) / 6 + sum(all_[f"{s}/young/average/average"] for s in SEXES) / 2
    head = points + common                      # the middle of everybody: parts are drawn on this one
    skin = base.triangles(quads["body"])
    keep = (head[:, 1] > 4.4) & (np.abs(head[:, 0]) < 2.8)
    skin = skin[keep[skin].all(axis=1)]
    around = base.Rays(head, skin[(head[skin][:, :, 1].min(1) > 4.0)])
    ctx = {"head": head, "skin": skin, "rays": around, "normals": base.normals(head, skin), "shut": -(all_["m:eye-left-closure"] + all_["m:eye-right-closure"])[:, 1]}
    parts = face.make(ctx) + hair.make(ctx) + clothes.make(ctx)

    eyes = [list(range(14598, 14670)), list(range(14670, 14742))]
    need = set(skin.ravel()) | set(eyes[0]) | set(eyes[1])
    for p in parts: p.fasten(head, skin); need |= set(p.to.ravel())
    old = np.array(sorted(need)); new = np.full(n, -1); new[old] = np.arange(len(old))

    blob, meta = bytearray(), {"points": len(old), "shapes": {}, "parts": {}, "eyes": [[int(new[i]) for i in e] for e in eyes]}
    def put(a, kind):
        a = np.ascontiguousarray(a, dtype=kind); at = len(blob); blob.extend(a.tobytes())
        while len(blob) % 4: blob.append(0)
        return [at, int(a.size)]
    meta["base"] = put(points[old], "<f4")
    shown = skin[(head[skin][:, :, 1].min(1) > 5.25) & (np.abs(head[skin][:, :, 0]).max(1) < .98)]          # what clothes always cover is not drawn, so it cannot show through
    meta["skin"] = put(new[shown], "<i4")
    m = ctx["mouth"]; meta["mouth"] = [float(v) for v in np.polyfit(np.abs(m[8:17, 0]), m[8:17, 1], 2)[::-1]]
    meta["tint"] = put(face.tint(ctx)[old], "<f4")
    for k, d in all_.items():
        d = d[old]; moved = np.where(np.abs(d).max(axis=1) > .0015)[0]
        size = float(np.abs(d).max()) or 1.0
        meta["shapes"][k] = {"scale": size / 32767, "at": put(moved, "<u2"), "by": put(np.round(d[moved] / size * 32767), "<i2")}
    for p in parts:
        meta["parts"].setdefault(p.kind, {}).setdefault(p.name, []).append(
            {"slot": p.slot, "line": p.line, "to": put(new[p.to], "<u2"), "hold": put(p.hold, "<f4"), "off": put(p.off, "<f4"), "uv": put(p.uv, "<f4"), "tris": put(p.tris, "<i4"), "count": len(p.points)})
    out = os.path.join(ROOT, "assets/people"); os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "parts.bin"), "wb") as f: f.write(blob)
    with open(os.path.join(out, "parts.json"), "w") as f: json.dump(meta, f, separators=(",", ":"))
    print(f"{len(old)} points, {len(skin)} skin triangles, {len(all_)} shapes, {sum(len(p.points) for p in parts)} points in {len(parts)} parts, {len(blob) / 1e6:.2f} MB, {time.time() - t0:.0f} s")
    print({k: sorted(v) for k, v in meta["parts"].items()})


if __name__ == "__main__":
    main()
