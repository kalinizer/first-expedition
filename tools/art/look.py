#!/usr/bin/env python3
"""Looks at a baked sheet the way the game does: layers stacked by the game's order, the game's own colours, and at the size people are played.
    python3 tools/art/look.py out.png who,who,... state:frame,state:frame,... [--sheet other/sprites.png ...] [--zoom .78] [--back] [--black]
With --sheet given more than once, each person gets a row for every sheet, so old and new stand under each other.
who: a name from WHO below, or parts joined with + (body_tunic+head_crop+hair_crop+main_axe) and, after a colon, skin.hair.cloth.trim"""
import argparse, json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent.parent
ORDER = dict(cape=(-2, 2.5), hair=(-1, -1), body=(0, 0), aura=(3.5, 2), grime=(1, 1), gear=(3, 3), head=(4, 4), mark=(5, 5), off=(6, -3), main=(7, 7))
INK, BLOOD = '0e0b14', ['8a1420', '4a0a14']
LEATHER, STEEL = ['1a1014', '2f1c20', '4a2f2c', '6d4a3c', '9a7056'], ['20243a', '4c5570', '7f8ba5', 'b7c4d6', 'eef6ff']
GOLD, BLUE = ['4a3020', '7a5530', 'b08a4a', 'e0bc6c', 'fdeab0'], ['1f4fae', '3f8ce8', '6cc0ff', 'b4e4ff', 'f6fdff']
FIRE, VIOLET = ['7a1c14', 'd8481c', 'ffa032', 'ffd678', 'fffbe0'], ['3a1f78', '7a48d8', 'ae86ff', 'd9c4ff', 'fbf6ff']
W = json.load(open(ROOT / 'data/worlds.json'))
ROWS = {}
for line in (ROOT / 'render/hero/Palettes.gd').read_text().split('\n'):          # the monsters' colours live only there
    k = line.strip().split(':')[0].strip('"')
    if k in ('goblin', 'slinger', 'raider', 'shaman') and '[[' in line:
        ROWS[k] = eval(line.strip().split(':', 1)[1].rstrip(',').replace('FIRE', 'FIRE').replace('VIOLET', 'VIOLET'))
WHO = {
    'warrior': 'body_mail+head_crop+hair_crop+main_sword+off_kite+gear_2:4.1.0.0', 'lancer': 'body_tunic+head_spiky+hair_spiky+main_spear:3.2.2.1',
    'berserker': 'body_apron+head_beard+hair_beard+main_axe:4.4.4.0', 'archer': 'body_vest+head_undercut+hair_undercut+main_bow:2.0.2.0',
    'mage': 'body_robe_slim+head_long+hair_long+main_staff_slim:5.3.5.0', 'cutpurse': 'body_leather_slim+head_bob+hair_bob+main_knife_slim:3.0.3.1',
    'miner': 'body_leather+head_bald+main_pick:1.0.3.0', 'cook': 'body_apron_slim+head_bun+hair_bun+main_knife_slim:4.1.6.1',
    'knight': 'cape_4+body_plate+gear_4+head_helm+hair_helm+main_sword+off_tower:4.1.1.2', 'sapper': 'body_mail+head_curly+hair_curly+main_hammer+gear_3:0.0.7.2',
    'farmer': 'body_tunic_slim+head_braid+hair_braid+main_fork_slim:4.2.6.3', 'rogue': 'body_rags+head_hood+hair_hood+main_stub:3.0.7.0',
    'goblin': 'body_goblin+head_goblin+main_club_gob:goblin', 'slinger': 'body_goblin_leather+head_goblin_cap+main_bow_gob:slinger',
    'raider': 'body_goblin_raider+head_goblin_raider+main_axe_gob:raider', 'shaman': 'body_goblin_robe+head_goblin_skull+main_staff_gob:shaman'}
BY = dict(attack=dict(main_bow='shoot', main_staff='cast', main_crook='shoot'), weapon_swing=dict(main_axe='chop', main_pick='chop', main_hammer='chop', main_club='chop'))


def strip(ramps):
    hexes = [INK] + [c for r in ramps[:5] for c in r] + LEATHER + STEEL + GOLD + list(ramps[5]) + BLOOD
    return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in hexes], float)


def colours(code):
    if code in ROWS:
        return strip(ROWS[code])
    s, h, c, t = (int(v) for v in code.split('.')); trim = W['trims'][t]
    return strip([W['skins'][s], W['hairs'][h], W['cloths'][c], trim['under'], trim['accent'], BLUE])


class Sheet:
    def __init__(s, png):
        png = Path(png); s.a = np.array(Image.open(png)).astype(int); s.j = json.loads(png.with_suffix('.json').read_text())

    def person(s, who, state, frame, back=False):
        """Colour and coverage of one frame, one sheet pixel a pixel."""
        parts, _, code = WHO.get(who, who).partition(':'); parts = parts.split('+'); j = s.j
        for p in parts:
            plain = p.replace('_slim', '').replace('_gob', ''); state = BY.get(state, {}).get(plain, state) if state in BY else state
        first, n = j['states'].get(state, j['states']['idle']); C = j['cell']; f = first + min(frame, n - 1) + (j['frames_per_view'] if back else 0)
        out = np.zeros((C, C), int)
        for p in sorted(parts, key=lambda p: -2.5 if back and p.startswith('main_bow') else ORDER[p.split('_')[0]][int(back)]):
            if p not in j['variants']:
                continue
            i = (j['variants'][p] * j['frames_per_view'] * 2 + f) * 6; x, y, w, h, l, t = j['rects'][i:i + 6]
            px = s.a[y:y + h, x:x + w]; v = out[t:t + h, l:l + w]; out[t:t + h, l:l + w] = np.where(px > 0, px, v)
        return colours(code or '4.1.2.0')[np.maximum(out - 1, 0)], out > 0


def played(rgb, a, zoom):
    """What the shader does: the nearest pixel, or below one screen pixel a pixel the mean of four."""
    H = int(round(a.shape[0] * zoom)); W_ = int(round(a.shape[1] * zoom)); wide = 1 / zoom
    ys, xs = np.meshgrid((np.arange(H) + .5) * wide, (np.arange(W_) + .5) * wide, indexing='ij')
    offs = [(-.25, -.25), (.25, -.25), (-.25, .25), (.25, .25)] if wide > 1.25 else [(0, 0)]
    c = np.zeros((H, W_, 3)); n = np.zeros((H, W_))
    for ox, oy in offs:
        y = np.clip((ys + oy * wide).astype(int), 0, a.shape[0] - 1); x = np.clip((xs + ox * wide).astype(int), 0, a.shape[1] - 1)
        c += rgb[y, x] * a[y, x][..., None]; n += a[y, x]
    return c / np.maximum(n, 1)[..., None], n >= (1.5 if len(offs) > 1 else .5)


def main():
    q = argparse.ArgumentParser(); q.add_argument('out'); q.add_argument('who'); q.add_argument('poses'); q.add_argument('--sheet', action='append')
    q.add_argument('--zoom', type=float, default=1.0); q.add_argument('--big', type=int, default=1); q.add_argument('--back', action='store_true'); q.add_argument('--black', action='store_true')
    q.add_argument('--crop', default='46,20,206,232'); a = q.parse_args()
    x0, y0, x1, y1 = (int(v) for v in a.crop.split(','))
    sheets = [Sheet(p) for p in a.sheet or [ROOT / 'assets/sprites.png']]; rows = []
    for who in a.who.split(','):
        for s in sheets:
            row = []
            for pose in a.poses.split(','):
                st, _, f = pose.partition(':'); rgb, on = s.person(who, st, int(f or 0), a.back)
                rgb, on = rgb[y0:y1, x0:x1], on[y0:y1, x0:x1]
                rgb, on = played(rgb, on, a.zoom)
                bg = np.array([84, 62, 48.]) if not a.black else np.array([190, 180, 165.])
                row.append(np.where(on[..., None], rgb if not a.black else 12.0, bg))
            rows.append(np.hstack(row))
    im = Image.fromarray(np.clip(np.vstack(rows), 0, 255).astype(np.uint8)); im.resize((im.width * a.big, im.height * a.big), 0).save(a.out); print(im.size)


if __name__ == '__main__':
    main()
