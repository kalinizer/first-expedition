#!/usr/bin/env python3
"""Draws every part in every pose and packs the sheet the game loads.   python3 tools/art/bake.py [part ...]
With part names it redraws only those and keeps the rest (drawings are cached in tools/art/.cache).

One byte per pixel: 0 is empty, otherwise the material number + 1 (mats.NAMES). The JSON holds, for every part, view and frame, where the
trimmed picture sits in the atlas and in the cell: [x, y, width, height, left, top]."""
import json, sys, math, pickle, hashlib
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
import rig, heads                                                                       # noqa: E402
from pix import paint, clean, edge, UNIT, ID                                            # noqa: E402
from cast import PARTS, BORROW                                                          # noqa: E402

CELL, FOOT, WIDTH = 252, 28, 8192
LIMIT = 8192            # many phone GPUs refuse a texture with a longer side
CACHE = HERE / '.cache'


def quantise(s, weapon, off=False):
    """Rounds what a head or a weapon depends on, and puts its anchor on a whole pixel."""
    if off:
        s.lean = round(s.lean / 14) * 14; s.far_hand = tuple(round(v / UNIT) * UNIT for v in s.far_hand)
    elif weapon:
        s.wa = round(s.wa / 9) * 9
        px = lambda v: round(v / UNIT) * UNIT
        dx, dy = px(s.near_hand[0]) - s.near_hand[0], px(s.near_hand[1]) - s.near_hand[1]
        s.near_hand = (s.near_hand[0] + dx, s.near_hand[1] + dy)
    else:
        s.head = round(s.head / 7) * 7; s.wind = round(s.wind / 24) * 24; s.lean = round(s.lean / 7) * 7
        s.neck = (round(s.neck[0] / UNIT) * UNIT, round(s.neck[1] / UNIT) * UNIT)
    return s


def picture(fn, s, opt):
    n = 4 if not opt.get('fine') else 6

    def d(p):
        p.push(CELL / 2 * UNIT + s.shift[0], (CELL - FOOT) * UNIT + s.shift[1]); p.push(0, 0, s.rot); fn(p, s); p.pop(); p.pop()
    a = edge(clean(paint(d, CELL, CELL)))
    face = opt.get('face')
    if face and not s.back and abs(s.rot) < 1:
        x, y = heads.eyes_at(s)
        heads.set_face(a, ID, (x + s.shift[0]) / UNIT + CELL / 2, (y + s.shift[1]) / UNIT + CELL - FOOT, s.mouth, s.blink, face.woman)
    ys, xs = np.nonzero(a >= 0)
    if len(ys) == 0:
        return 0, 0, np.zeros((1, 1), np.uint8)
    y0, x0, y1, x1 = ys.min(), xs.min(), ys.max() + 1, xs.max() + 1
    return int(x0), int(y0), (a[y0:y1, x0:x1] + 1).astype(np.uint8)


def draw(name):
    fn, build, opt = PARTS[name]
    out, seen = [], {}
    for back, st, f in rig.FRAMES:
        s = rig.drawing(st, f, back, build)
        if opt.get('snap'):
            quantise(s, opt.get('weapon'), opt.get('off'))
            if (s.two or s.pull or s.nock) and opt.get('weapon') or s.rot:
                key = None
            elif opt.get('off'):
                key = (back, s.lean); at = s.far_hand
            elif opt.get('weapon'):
                key = (back, s.wa, st if s.smear else ''); at = s.near_hand
            else:
                key = (back, s.head, s.wind, s.lean, s.mouth, s.blink); at = s.neck
            if key and key in seen and not s.shift[0]:
                x, y, px, at0 = seen[key]
                if not px.any():                    # nothing to see from here, so there is nothing to move
                    out.append((0, 0, px)); continue
                out.append((x + round((at[0] - at0[0]) / UNIT), y + round((at[1] - at0[1]) / UNIT), px)); continue
        x, y, px = picture(fn, s, opt)
        out.append((x, y, px))
        if opt.get('snap') and key and not s.shift[0]:
            seen[key] = (x, y, px, at)
    CACHE.mkdir(exist_ok=True)
    pickle.dump(out, open(CACHE / (name + '.pkl'), 'wb'))
    return name, len({p.tobytes() for _, _, p in out})


def hands(build):
    """Where both hands are in every drawing, in cell pixels: main x, y, off x, y. The game's tests hold the weapons against this."""
    out = []
    for back, st, f in rig.FRAMES:
        s = rig.drawing(st, f, back, build); r = math.radians(s.rot)
        for x, y in (s.near_hand, s.far_hand):
            out += [round((x * math.cos(r) - y * math.sin(r) + s.shift[0]) / UNIT + CELL / 2), round((x * math.sin(r) + y * math.cos(r) + s.shift[1]) / UNIT + CELL - FOOT)]
    return out


def pack(sizes):
    """Shelves, tallest first, one empty pixel between neighbours."""
    where, x, y, shelf = {}, 1, 1, 0
    for i in sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0])):
        w, h = sizes[i]
        if x + w + 1 > WIDTH:
            x, y, shelf = 1, y + shelf + 1, 0
        where[i] = (x, y); x += w + 1; shelf = max(shelf, h)
    return where, y + shelf + 1


def main():
    want = sys.argv[1:]
    todo = [k for k in PARTS if not want or k in want or any(w.endswith('*') and k.startswith(w[:-1]) for w in want) or not (CACHE / (k + '.pkl')).exists()]
    with Pool(4) as pool:
        for name, n in pool.imap_unordered(draw, todo, chunksize=1):
            print('%-22s %3d pictures' % (name, n), flush=True)
    names = list(PARTS) + [b for b, t in BORROW.items() if b not in PARTS and t in PARTS]
    unique, index, frames = [], {}, []
    for k in names:
        for x, y, px in pickle.load(open(CACHE / ((k if k in PARTS else BORROW[k]) + '.pkl'), 'rb')):
            key = (px.shape, px.tobytes())
            if key not in index:
                index[key] = len(unique); unique.append(px)
            frames.append((index[key], x, y))
    for i, x, y in frames:
        assert x >= 0 and y >= 0 and x + unique[i].shape[1] <= CELL and y + unique[i].shape[0] <= CELL, 'a part reaches outside its cell'
    where, height = pack([(u.shape[1], u.shape[0]) for u in unique])
    height = (height + 3) // 4 * 4
    assert max(WIDTH, height) <= LIMIT, 'the sheet is too large for a phone: %d x %d' % (WIDTH, height)
    img = np.zeros((height, WIDTH), np.uint8)
    for i, u in enumerate(unique):
        x, y = where[i]; img[y:y + u.shape[0], x:x + u.shape[1]] = u
    out = HERE.parent.parent / 'assets'
    Image.fromarray(img).save(out / 'sprites.png', optimize=True)
    states, s0 = {}, 0
    for st, n in rig.STATES:
        states[st] = [s0, n]; s0 += n
    rects = [v for i, x, y in frames for v in (*where[i], unique[i].shape[1], unique[i].shape[0], x, y)]
    (out / 'sprites.json').write_text(json.dumps({'cell': CELL, 'foot': FOOT, 'ppm': 56, 'atlas': [WIDTH, height], 'frames_per_view': rig.FPV, 'states': states,
                                                  'variants': {k: i for i, k in enumerate(names)}, 'hands': {'man': hands(rig.MAN), 'slim': hands(rig.WOMAN), 'gob': hands(rig.GOBLIN)}, 'rects': rects}, separators=(',', ':')))
    print(img.shape, len(names), 'parts', len(frames), 'frames', len(unique), 'different')


if __name__ == '__main__':
    main()
