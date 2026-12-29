#!/usr/bin/env python3
"""Draws the boss in every pose and packs assets/boss.png and boss.json, in the same format as bake.py: one byte a pixel, 56 pixels to a metre.
python3 tools/art/bake_boss.py      two minutes on four cores; HALF=2 in front uses two processes"""
import json, os, sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
import rig, boss                                                                         # noqa: E402
from pix import UNIT                                                                     # noqa: E402

PX = UNIT / boss.S                       # one pixel in his own drawing units
WIDTH = 4096


def quantise(s, opt):
    """Rounds what a loose part depends on, so that frames that look alike are stored once. Returns (key, anchor)."""
    px = lambda v: tuple(round(q / PX) * PX for q in v)
    if opt.get('off'):
        s.lean = round(s.lean / 14) * 14; s.far_hand = px(s.far_hand); return (s.back, s.lean), s.far_hand
    if opt.get('weapon'):
        s.wa = round(s.wa / 8) * 8; s.near_hand = px(s.near_hand); return (s.back, s.wa), s.near_hand
    s.head = round(s.head / 7) * 7; s.wind = round(s.wind / 24) * 24; s.lean = round(s.lean / 7) * 7; s.neck = px(s.neck)
    return (s.back, s.head, s.wind, s.lean, s.mouth, s.blink), s.neck


def draw(name):
    fn, opt = boss.PARTS[name]; out, seen = [], {}
    for back, st, f in rig.FRAMES:
        s = boss.pose(st, f, back); key = None
        if opt.get('snap'):
            key, at = quantise(s, opt); at = tuple(at)
            if s.rot or s.shift[0]:
                key = None
            if key in seen:
                x, y, pic, a0 = seen[key]; out.append((x + round((at[0] - a0[0]) / PX), y + round((at[1] - a0[1]) / PX), pic)); continue
        a = boss.canvas(fn, s); ys, xs = np.nonzero(a >= 0); y0, x0, y1, x1 = ys.min(), xs.min(), ys.max() + 1, xs.max() + 1
        pic = (a[y0:y1, x0:x1] + 1).astype(np.uint8); out.append((int(x0), int(y0), pic))
        if key:
            seen[key] = (int(x0), int(y0), pic, at)
    return name, out


def main():
    from bake import pack
    names = list(boss.PARTS)
    with Pool(int(os.environ.get('HALF', 4))) as pool:
        drawn = dict(pool.imap_unordered(draw, names, chunksize=1))
    unique, index, frames = [], {}, []
    for k in names:
        for x, y, pic in drawn[k]:
            key = (pic.shape, pic.tobytes())
            if key not in index:
                index[key] = len(unique); unique.append(pic)
            h, w = pic.shape
            assert x >= 0 and y >= 0 and x + w <= boss.CELL and y + h <= boss.CELL, '%s reaches outside its cell' % k
            frames.append((index[key], x, y))
    where, height = pack([(u.shape[1], u.shape[0]) for u in unique]); height = (height + 3) // 4 * 4
    img = np.zeros((height, WIDTH), np.uint8)
    for i, u in enumerate(unique):
        x, y = where[i]; img[y:y + u.shape[0], x:x + u.shape[1]] = u
    out = HERE.parent.parent / 'assets'; Image.fromarray(img, 'L').save(out / 'boss.png', optimize=True)
    states, s0 = {}, 0
    for st, n in rig.STATES:
        states[st] = [s0, n]; s0 += n
    rects = [v for i, x, y in frames for v in (*where[i], unique[i].shape[1], unique[i].shape[0], x, y)]
    (out / 'boss.json').write_text(json.dumps({'cell': boss.CELL, 'foot': boss.FOOT, 'ppm': 56, 'atlas': [WIDTH, height], 'frames_per_view': rig.FPV, 'states': states,
                                               'variants': {k: i for i, k in enumerate(names)}, 'rects': rects}, separators=(',', ':')))
    print(img.shape, len(frames), 'frames', len(unique), 'different')


if __name__ == '__main__':
    main()
