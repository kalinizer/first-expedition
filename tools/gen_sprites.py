#!/usr/bin/env python3
"""Draws the boss as palette-index pixel art and packs assets/boss.png and .json. Needs numpy + Pillow.

People and goblins are not drawn here any more: see tools/art/bake.py.

    python3 tools/gen_sprites.py            (about two minutes)
    python3 tools/gen_sprites.py --sheet    (also writes a coloured contact sheet to /tmp/contact.png)

The PNGs it writes are already in assets/, so you only need this to change the art. The drawing lives in tools/sprites/:
canvas.py (shapes), rig.py (poses), people.py (clothes, armour, heads), held.py (weapons, shields), monsters.py.

What a pixel holds:  red   = palette slot * 16 + 8          green = shade * 16 + 8 (8 is the slot's own colour)
                     blue  = surface slope, x in the high four bits and y in the low four
Frames are trimmed and identical ones are stored once. "rects" in the JSON holds [x, y, width, height, left, top] for every
frame of every part, in the order part * frames_per_view * 2 + frame. left and top are where the trimmed picture sits in a
cell-sized square, and "foot" is how many pixels of that square are below the ground.
"""
import json, sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "assets"
sys.path.insert(0, str(HERE / "sprites"))
sys.dont_write_bytecode = True
import rig, people, held, monsters                                                   # noqa: E402
from canvas import Canvas                                                            # noqa: E402

PEOPLE = {}
for k in ("tunic", "apron", "vest", "robe", "mail", "plate"):
    PEOPLE["body_" + k] = people.dress_up(k)
for k in ("goblin", "goblin_leather", "goblin_robe", "goblin_raider"):
    PEOPLE["body_" + k] = monsters.goblin({"goblin": "plain"}.get(k, k.split("_")[-1]))
for k in ("coat", "dress", "rags", "leather"):
    PEOPLE["body_" + k] = people.dress_up(k)
for k in ("tunic", "vest", "robe", "coat", "mail", "plate", "leather"):
    PEOPLE["body_%s_slim" % k] = people.dress_up(k, True)
for k in people.HAIR:
    PEOPLE["head_" + k] = people.head(k)
for k in ("goblin", "goblin_cap", "goblin_skull", "goblin_raider"):
    PEOPLE["head_" + k] = monsters.goblin_head({"goblin": "plain"}.get(k, k.split("_")[-1]))
for k in ("sword", "greatsword", "knife", "spear", "fork", "axe", "pick", "hammer", "bow", "staff", "crook", "stub", "club", "cleaver"):
    PEOPLE["main_" + k] = held.weapon(k)
for k in ("round", "buckler", "kite", "tower"):
    PEOPLE["off_" + k] = held.offhand(k)
for k in range(2, 7):
    PEOPLE["gear_%d" % k] = people.gear(k)
for k in range(4, 7):
    PEOPLE["cape_%d" % k] = people.cape(k)
PEOPLE["aura_rune"] = people.rune(False)
PEOPLE["aura_rune_high"] = people.rune(True)
for k in ("scar", "paint", "patch", "freckles", "burn", "ink"):
    PEOPLE["mark_" + k] = people.mark(k)
PEOPLE["grime_worn"] = people.grime(1)
PEOPLE["grime_blood"] = people.grime(2)
BOSS = {"body_chief": monsters.chief_body, "head_chief": monsters.chief_head("on"), "main_cleaver": monsters.chief_cleaver, "off_door": monsters.door,
        "head_chief_bare": monsters.chief_head("bare")}

# name -> parts, cell, detail, where the 64-unit rig sits in the cell, pixels below the ground
# Only the boss is still drawn here. People and goblins are tools/art/bake.py's; this script must never write sprites.png again.
SHEETS = {"boss": (BOSS, 176, 2.0, (12, 23), 10)}
FRAMES = [(back, st, f) for back in (False, True) for st, n in rig.STATES for f in range(n)]


def draw(job):
    sheet, part = job
    parts, cell, detail, off, _ = SHEETS[sheet]
    fn = parts[part]
    out = []
    for back, st, f in FRAMES:
        p = rig.pose(st, f)
        if back:
            p = rig.turned(p, st)
        c = Canvas(cell, p["rot"], (rig.CX, rig.FOOT), (p["shift"][0] + off[0], p["shift"][1] + off[1]), detail)
        fn(c, p, back)
        c.tidy()
        if not getattr(fn, "bare", False):
            c.outline()
        px = c.pixels()
        ys, xs = np.nonzero(px[..., 3])
        if len(ys) == 0:
            raise SystemExit("%s %s %d %s drew nothing" % (part, st, f, back))
        x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        out.append((int(x0), int(y0), px[y0:y1, x0:x1].copy()))
    return out


def pack(sizes, width):
    """Shelves, tallest first, one empty pixel between neighbours."""
    where, x, y, shelf = {}, 1, 1, 0
    for i in sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0])):
        w, h = sizes[i]
        if x + w + 1 > width:
            x, y, shelf = 1, y + shelf + 1, 0
        where[i] = (x, y)
        x += w + 1
        shelf = max(shelf, h)
    return where, y + shelf + 1


def bake(name, pool):
    parts, cell, detail, _, foot = SHEETS[name]
    drawn = pool.map(draw, [(name, k) for k in parts], chunksize=1)
    unique, index, frames = [], {}, []
    for part in drawn:
        for x0, y0, px in part:
            key = (px.shape, px.tobytes())
            if key not in index:
                index[key] = len(unique)
                unique.append(px)
            frames.append((index[key], x0, y0))
    width = 1536
    where, height = pack([(u.shape[1], u.shape[0]) for u in unique], width)
    height = (height + 3) // 4 * 4
    img = np.zeros((height, width, 4), np.uint8)
    for i, u in enumerate(unique):
        x, y = where[i]
        img[y:y + u.shape[0], x:x + u.shape[1]] = u
    Image.fromarray(img).save(OUT / (name + ".png"), optimize=True)
    rects = [[*where[i], unique[i].shape[1], unique[i].shape[0], x0, y0] for i, x0, y0 in frames]
    states, s0 = {}, 0
    for st, n in rig.STATES:
        states[st] = [s0, n]
        s0 += n
    meta = {"cell": cell, "foot": foot, "atlas": [width, height], "frames_per_view": rig.FPV, "states": states,
            "variants": {k: i for i, k in enumerate(parts)}, "rects": [n for r in rects for n in r]}
    (OUT / (name + ".json")).write_text(json.dumps(meta, separators=(",", ":")))
    print(name, img.shape, len(parts), "parts,", len(frames), "frames,", len(unique), "different")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    with Pool(4) as pool:
        for sheet in SHEETS:
            bake(sheet, pool)
