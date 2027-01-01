#!/usr/bin/env python3
"""Measures the pictures of tests/SeeThem.gd: see.py <folder>. Brightness is 0 to 255 as the eye weighs it (Rec. 709).
body = people without their ink line, ground = what lies within 14 pixels round them, apart = body against ground.
calm = how far the ground itself swings between its darkest and lightest tenth, in the middle of the picture."""
import glob, json, sys
import numpy as np
from PIL import Image, ImageFilter


def luma(path): return np.asarray(Image.open(path).convert("RGB")).astype(float) @ [.2126, .7152, .0722]
def grown(mask, n): return np.asarray(Image.fromarray((mask * 255).astype("uint8")).filter(ImageFilter.MaxFilter(2 * n + 1))) > 0


out = []
for f in sorted(glob.glob(sys.argv[1] + "/*_with.png")):
    k = f[:-9]; a = np.asarray(Image.open(f).convert("RGB")).astype(int); b = np.asarray(Image.open(k + "_without.png").convert("RGB")).astype(int)
    who = json.load(open(k + "_who.json")); L = a @ [.2126, .7152, .0722]; G = b @ [.2126, .7152, .0722]
    mask = abs(a - b).sum(2) > 24; near = grown(mask, 14) & ~grown(mask, 2); H, W = L.shape; row = {"name": k.split("/")[-1]}
    for side, team in (("ours", 0), ("theirs", 1)):
        body = np.zeros_like(mask); tall = []
        for u in who:
            if u["team"] != team: continue
            (fx, fy), (hx, hy) = u["foot"], u["head"]; h = fy - hy; tall.append(h)
            body[max(0, int(hy - h * .1)):max(0, int(fy + h * .08)), max(0, int(fx - h * .34)):max(0, int(fx + h * .34))] = True
        v = L[body & mask]; v = v[v > 16]                                   # below that it is ink
        g = G[grown(body & mask, 14) & near]
        if len(v) < 50 or len(g) < 50: continue
        row[side] = dict(body=round(float(np.median(v))), top=round(float(np.percentile(v, 85))), ground=round(float(np.median(g))), tall=round(float(np.median(tall))))
        row[side]["apart"] = row[side]["body"] - row[side]["ground"]
    mid = G[int(H * .2):int(H * .8), int(W * .15):int(W * .85)]; row["calm"] = round(float(np.percentile(mid, 90) - np.percentile(mid, 10)))
    out.append(row); print(row["name"], "calm", row["calm"], *[f"{s} {row[s]}" for s in ("ours", "theirs") if s in row])
json.dump(out, open(sys.argv[1] + "/see.json", "w"), indent=1)
