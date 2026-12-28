"""Puts a whole person together for looking at: python3 compose.py out.png"""
import sys, math, numpy as np
import rig, bodies, heads, held
from pix import *

W, H, FOOT = 248, 248, 24


def layer(fn, s, face=None):
    def d(p):
        p.push(W / 2 * UNIT + s.shift[0], (H - FOOT) * UNIT + s.shift[1]); p.push(0, 0, s.rot); fn(p, s); p.pop(); p.pop()
    a = clean(paint(d, W, H))
    a = edge(a)
    if face and not s.back and abs(s.rot) < 1 and abs(s.head) < 24:
        x, y = heads.eyes_at(s)
        heads.set_face(a, ID, (x + s.shift[0]) / UNIT + W / 2, (y + s.shift[1]) / UNIT + H - FOOT, s.mouth, s.blink, face.woman)
    return a


def person(outfit, style, weapon, st, f, back=False, build=rig.MAN):
    s = rig.pose(st, f, back, build)
    out = np.full((H, W), -1)
    if not back:
        out = over(out, layer(lambda p, s: heads.draw_behind(p, s, style), s))
    out = over(out, layer(outfit, s))
    out = over(out, layer(lambda p, s: heads.draw(p, s, style), s, style))
    if weapon:
        out = over(out, layer(lambda p, s: held.draw(p, s, weapon), s))
    return out


def goblin(st, f, back=False, weapon='cleaver'):
    import monsters
    s = rig.pose(st, f, back, rig.GOBLIN)
    out = layer(monsters.raider, s)
    hd, wp = layer(monsters.head, s), layer(lambda p, s: monsters.held_by_goblin(p, s, weapon), s)
    return over(over(out, hd), wp)


PICK = [(0, 'idle', 0), (0, 'walk', 0), (0, 'weapon_swing', 2), (0, 'weapon_swing', 4), (0, 'cast', 2), (0, 'cast', 4), (1, 'idle', 0), (1, 'walk', 2), (1, 'weapon_swing', 4), (0, 'chop', 3), (0, 'hit', 1), (0, 'death', 4)]
if __name__ == '__main__':
    who = dict(sword=lambda q: person(bodies.coat, heads.Spiky, 'sword', *q), mage=lambda q: person(bodies.robe, heads.Long, 'staff', *q, build=rig.WOMAN), goblin=lambda q: goblin(*q))[sys.argv[2]]
    ims = [who((st, f, bool(b)))[50:236, 30:230] for b, st, f in PICK]
    show(np.vstack([np.hstack(ims[i:i + 6]) for i in (0, 6)]), sys.argv[1], 2)
