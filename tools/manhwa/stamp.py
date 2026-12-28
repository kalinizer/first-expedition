"""Faces set by hand, pixel by pixel. Rows run top to bottom, '.' leaves the drawing as it is."""
import math
from pix import PAL
KEY = {'1': 'skin0', '2': 'skin1', '3': 'skin2', '4': 'skin3', '5': 'skin4', 'k': 'ink0', 'h': 'hair0', 'H': 'hair1', 'w': 'steel4', 'v': 'steel3', 'b': 'blue1', 'B': 'blue0', 'r': 'red1', 'R': 'red0'}

CALM = (6, 3, [          # the eyes' middle sits at column 6, row 3
    '...........--',
    '..hh4444hhh--',
    '.444hh4hh332-',
    '.4kkk44kkk32-',
    '.4wBk454bw32-',
    '.44334543332-',
    '.4444454332--',
    '.3444442332--',
    '..344211332--',
    '...3443332---',
    '....33432----',
    '.....322-----',
])
SHOUT = (6, 3, [
    '...........--',
    '..hh44443hh--',
    '..4hhh4hh332-',
    '..kkk44kkk32-',
    '..4wB454bw32-',
    '..344454332--',
    '...34442332--',
    '...34211132--',
    '...34wwv12---',
    '....31R12----',
    '....33112----',
    '.....332-----',
])


def at(face, hx, hy, rot, s, u):
    """Pixel of the point between the eyes, for a head at joint (hx, hy)."""
    x, y = (face[0] - 6) * s, (face[1] - 482) * s
    r = math.radians(rot)
    return (hx + x * math.cos(r) - y * math.sin(r)) / u, (hy + x * math.sin(r) + y * math.cos(r)) / u


def put(a, st, px, py, key=KEY, pal=PAL):
    cx, cy, rows = st
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c == '-':
                y, x = int(py) - cy + j, int(px) - cx + i
                if pal.ramp[a[y, x]] == 'skin' or a[y, x] < 0:
                    a[y, x] = -1
            elif c != '.':
                y, x = int(py) - cy + j, int(px) - cx + i
                a[y, x] = pal.id[key[c]]
    return a


KEY.update(c='blue2', H='hair1', l='red2')
P_NEAR = (7, 3, [
    '....kkkkkk....',
    '..kkkkkkkkkk..',
    'kkkvwBkkBwwkk.',
    '.k.wwbkkbww.k.',
    '...3wbbcbw3...',
    '....3wccw3....',
    '......33......',
])
P_FAR = (5, 3, [
    '...kkkkkk.',
    '.kkkkkkkkk',
    '.kwBkkBwkk',
    '..wbkkbw.k',
    '..3bbcw3..',
    '...3cw3...',
])
P_MOUTH = (5, 0, [
    '..11111111.',
    '..1..22....',
    '...........',
    '...33333...',
    '....222....',
])
P_NOSE = (2, 0, ['...2', '1..1', '.211'])
P_EYE = 1
