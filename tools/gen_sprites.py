#!/usr/bin/env python3
"""Draws every character as palette-index pixel art and packs it. Needs numpy + Pillow.

    python3 tools/gen_sprites.py            (about three minutes)
    python3 tools/gen_sprites.py sprites    (one sheet only)

The PNGs it writes are already in assets/, so you only need this to change the art. The drawing lives in tools/sprites/:
canvas.py (shapes), rig.py (poses), people.py (clothes, armour), anime.py (heads), held.py (weapons, shields), monsters.py, anime_gob.py.

What a pixel holds:  red   = palette slot * 16 + 8          green = shade * 16 + 8 (8 is the slot's own colour)
                     blue  = surface slope, x in the high four bits and y in the low four
Frames are trimmed and identical ones are stored once. "rects" in the JSON holds [x, y, width, height, left, top] for every
frame of every part, in the order part * frames_per_view * 2 + frame. left and top are where the trimmed picture sits in a
cell-sized square, "foot" is how many pixels of that square are below the ground, and "ppm" how many pixels make one metre.
A part and a pose that never meet (a bow in a chop) are not drawn: they show the first idle frame, see USES.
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
import rig, people, held, monsters, anime, anime_gob                                                   # noqa: E402
from canvas import Canvas                                                            # noqa: E402

PEOPLE = {}
for k in ("tunic", "apron", "vest", "robe", "mail", "plate"):
    PEOPLE["body_" + k] = people.dress_up(k)
for k in ("goblin", "goblin_leather", "goblin_robe", "goblin_raider"):
    PEOPLE["body_" + k] = monsters.goblin({"goblin": "plain"}.get(k, k.split("_")[-1]))
for k in ("coat", "leather"):
    PEOPLE["body_" + k] = people.dress_up(k)
for k in ("tunic", "vest", "robe", "coat", "mail", "plate", "leather", "apron", "dress"):
    PEOPLE["body_%s_slim" % k if k != "dress" else "body_dress"] = people.dress_up(k, True)
for k in anime.HAIR:
    PEOPLE["head_" + k] = anime.head(k)
    PEOPLE["head_%s_b" % k] = anime.head(k + "_b")
for k in ("goblin", "goblin_cap", "goblin_skull", "goblin_raider"):
    PEOPLE["head_" + k] = anime_gob.goblin_head({"goblin": "plain"}.get(k, k.split("_")[-1]))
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
    PEOPLE["mark_" + k] = anime.mark(k)
PEOPLE["grime_worn"] = people.grime(1)
PEOPLE["grime_blood"] = people.grime(2)
BOSS = {"body_chief": monsters.chief_body, "head_chief": monsters.chief_head("on"), "main_cleaver": monsters.chief_cleaver, "off_door": monsters.door,
        "head_chief_bare": monsters.chief_head("bare")}

# name -> parts, cell, detail, where the 64-unit rig sits in the cell, pixels below the ground, atlas width, pixels per metre
SHEETS = {"sprites": (PEOPLE, 160, 2.0, (8, 14), 12, 2048, 56), "boss": (BOSS, 176, 2.0, (12, 23), 10, 1536, 28)}
FRAMES = [(back, st, f) for back in (False, True) for st, n in rig.STATES for f in range(n)]
ALWAYS = {"idle", "walk", "block", "hit", "death"}
BLADE, HEAVY = {"weapon_swing", "attack", "panic"}, {"chop", "attack", "panic"}
# Which actions a part is ever seen in, besides ALWAYS. A part that is not here is seen in all of them.
USES = {"body_goblin": {"chop"}, "body_goblin_leather": {"shoot"}, "body_goblin_robe": {"cast"}, "body_goblin_raider": {"chop"},
        "head_goblin": {"chop"}, "head_goblin_cap": {"shoot"}, "head_goblin_skull": {"cast"}, "head_goblin_raider": {"chop"},
        "main_sword": BLADE, "main_greatsword": BLADE, "main_knife": BLADE, "main_stub": BLADE, "main_cleaver": BLADE, "main_fork": BLADE,
        "main_spear": {"attack", "panic"}, "main_axe": HEAVY, "main_pick": HEAVY, "main_hammer": HEAVY, "main_club": HEAVY,
        "main_bow": {"shoot", "panic"}, "main_crook": {"shoot", "panic"}, "main_staff": {"cast", "panic"},
        "off_round": BLADE, "off_buckler": BLADE, "off_kite": BLADE, "off_tower": BLADE}


def seen(sheet, part, state):
    if sheet == "boss":
        return state in ALWAYS or state in ("weapon_swing", "attack")
    return state in ALWAYS or part not in USES or state in USES[part]


def draw(job):
    sheet, part = job
    parts, cell, detail, off = SHEETS[sheet][:4]
    fn = parts[part]
    out = []
    for back, st, f in FRAMES:
        if not seen(sheet, part, st):
            out.append(out[0 if not back else rig.FPV])
            continue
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
    parts, cell, _, _, foot, width, ppm = SHEETS[name]
    drawn = pool.map(draw, [(name, k) for k in parts], chunksize=1)
    unique, index, frames = [], {}, []
    for part in drawn:
        for x0, y0, px in part:
            key = (px.shape, px.tobytes())
            if key not in index:
                index[key] = len(unique)
                unique.append(px)
            frames.append((index[key], x0, y0))
    where, height = pack([(u.shape[1], u.shape[0]) for u in unique], width)
    height = (height + 3) // 4 * 4
    img = np.zeros((height, width, 4), np.uint8)
    for i, u in enumerate(unique):
        x, y = where[i]
        img[y:y + u.shape[0], x:x + u.shape[1]] = u
    # Written beside the old one and swapped in whole, so a run that is stopped halfway leaves the old art intact
    Image.fromarray(img).save(OUT / (name + ".tmp"), format="PNG", optimize=True)
    rects = [[*where[i], unique[i].shape[1], unique[i].shape[0], x0, y0] for i, x0, y0 in frames]
    states, s0 = {}, 0
    for st, n in rig.STATES:
        states[st] = [s0, n]
        s0 += n
    meta = {"cell": cell, "foot": foot, "ppm": ppm, "atlas": [width, height], "frames_per_view": rig.FPV, "states": states,
            "variants": {k: i for i, k in enumerate(parts)}, "rects": [n for r in rects for n in r]}
    (OUT / (name + ".json")).write_text(json.dumps(meta, separators=(",", ":")))
    (OUT / (name + ".tmp")).replace(OUT / (name + ".png"))
    print(name, img.shape, len(parts), "parts,", len(frames), "frames,", len(unique), "different, %.1f MB in memory" % (img.size / 1e6))


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    with Pool(4) as pool:
        for sheet in sys.argv[1:] or SHEETS:
            bake(sheet, pool)
