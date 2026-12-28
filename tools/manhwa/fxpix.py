"""Sword light in pixels: bands of blue with stepped edges, thin at both ends, broken into streaks at the tail."""
import math, numpy as np
from pix import PAL


def crescent(w, h, cx, cy, r, tilt, a0, a1, thick, rot=0.0, seed=4):
    """Everything in pixels; angles in degrees, a1 is the leading end. Returns palette ids, -1 for empty."""
    out = np.full((h, w), -1)
    y, x = np.mgrid[0:h, 0:w] + .5
    t = math.radians(rot); dx, dy = x - cx, y - cy
    u, v = dx * math.cos(t) + dy * math.sin(t), (-dx * math.sin(t) + dy * math.cos(t)) / tilt
    rad = np.hypot(u, v); ang = np.degrees(np.arctan2(v, u))
    ang = np.where(ang > a1, ang - 360, ang)
    f = (ang - a0) / (a1 - a0)
    on = (f > 0) & (f < 1)
    f = np.clip(f, 0, 1)
    wd = thick * np.sin(f ** 1.9 * math.pi) ** .85
    d = (r - rad) / np.maximum(wd, 1e-3)                    # 0 at the outer edge, 1 at the inner
    R = np.random.default_rng(seed); streak = R.random(400)[(rad * .55).astype(int) % 400]
    keep = f > streak * .55 * np.clip(d * 1.3, 0, 1)
    b = [PAL.id['blue%d' % i] for i in range(4)]
    m = on & (d >= 0) & (d < 1) & keep & (wd > .5)
    out[m & (d < 1.0)] = b[0]
    out[m & (d < .74)] = b[1]
    out[m & (d < .46)] = b[2]
    out[m & (d < .26)] = b[3]
    return out


def over(a, b, dx=0, dy=0):
    """b on top of a, both palette ids."""
    a = a.copy(); H, W = a.shape; h, w = b.shape
    y0, x0 = max(0, dy), max(0, dx); y1, x1 = min(H, dy + h), min(W, dx + w)
    s = b[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
    a[y0:y1, x0:x1] = np.where(s >= 0, s, a[y0:y1, x0:x1])
    return a
