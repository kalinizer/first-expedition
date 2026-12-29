"""Black ink for the base screen: the torn shape the stores hang in, a blot behind a face, and a dry smear behind a name.
Run: python tools/art/ink.py assets/ink"""
import sys
import numpy as np
from PIL import Image


def noise(w, h, cx, cy, seed, octaves=5):
    r = np.random.RandomState(seed); out = np.zeros((h, w)); amp = 1.0; tot = 0
    for o in range(octaves):
        a, b = max(1.5, cx / 2 ** o), max(1.5, cy / 2 ** o); g = r.rand(int(h / b) + 3, int(w / a) + 3).astype(np.float32)
        out += amp * np.asarray(Image.fromarray(g).resize((int(g.shape[1] * a), int(g.shape[0] * b)), Image.BICUBIC))[:h, :w]; tot += amp; amp *= .58
    return out / tot - .5


def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def drops(a, near, n, seed, big):
    """Spatter, thickest close to the edge."""
    r = np.random.RandomState(seed); h, w = a.shape; yy, xx = np.mgrid[0:h, 0:w]; put = 0
    for _ in range(n * 40):
        x, y = r.randint(4, w - 4), r.randint(2, h - 4)
        if not (.02 < near[y, x] < 1) or r.rand() > near[y, x] ** 1.6: continue
        s = big * r.rand() ** 3 + .7; g = int(s + 3); x0, x1, y0, y1 = max(0, x - g), min(w, x + g), max(0, y - g), min(h, y + g)
        d = np.hypot((xx[y0:y1, x0:x1] - x) * r.uniform(.8, 1.2), (yy[y0:y1, x0:x1] - y) * r.uniform(.6, 1.1)); a[y0:y1, x0:x1] = np.maximum(a[y0:y1, x0:x1], smooth(s + .8, s - .6, d) * r.uniform(.55, 1)); put += 1
        if put >= n: break
    return a


def save(name, a):
    im = np.zeros(a.shape + (4,), np.uint8); im[..., :3] = 255; im[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8); Image.fromarray(im).save(name)          # white: the client gives it its colour


out = sys.argv[1]
# the hanging shape: long and thin at the ends, deep in the middle, torn along its lower edge
W, H = 1536, 320; y, x = np.mgrid[0:H, 0:W].astype(float); u = np.abs(x / W - .5) * 2
deep = np.interp(u, [0, .10, .20, .34, .55, .80, .93, 1.0], [272, 262, 214, 158, 128, 104, 60, -20])
d = deep - y + noise(W, H, 130, 90, 1) * 70 + noise(W, H, 22, 30, 2, 4) * 34                      # broad tears, then bristles
a = smooth(-4, 9, d); holes = noise(W, H, 26, 14, 3, 4); a *= 1 - smooth(.10, .17, holes) * smooth(46, 6, d); save(f"{out}/hang.png", drops(a, np.clip(1 + d / 46, 0, 1) * (d < 0), 620, 4, 4.5))
# a blot, wider than tall
W = H = 256; y, x = np.mgrid[0:H, 0:W].astype(float); X, Y = (x - 128) / 128, (y - 122) / 128; t = np.arctan2(Y, X); r_ = np.hypot(X * 1.02, Y * 1.10)
d = (.70 - r_) * 128 + noise(W, H, 60, 46, 11) * 46 + noise(W, H, 12, 9, 12, 3) * 24
a = smooth(-3, 6, d) * (1 - smooth(.12, .2, noise(W, H, 14, 9, 13, 3)) * smooth(26, 2, d)); save(f"{out}/blot.png", drops(a, np.clip(1 + d / 30, 0, 1) * (d < 0), 130, 14, 3.5))
# a dry smear, left to right: solid where the brush was put down, hairs where it was lifted
W, H = 512, 144; y, x = np.mgrid[0:H, 0:W].astype(float); u, v = x / W, y / H
bristle = noise(W, H, 420, 7, 21, 4); d = np.minimum((.5 - np.abs(v - .5)) * H - 9, np.minimum(x - 8, 1e9)) + noise(W, H, 90, 22, 22) * 26
a = smooth(-2, 6, d) * smooth(.62, .30, u - .70 + (bristle + .5) * .50); save(f"{out}/smear.png", drops(a, np.clip(1 + d / 14, 0, 1) * (d < 0) * smooth(1, .4, u), 70, 24, 2.6))
