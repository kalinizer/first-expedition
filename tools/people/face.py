"""What ink does on a face: lids, brows, the line of the mouth. Each lies on the skin and moves with it. Also where the skin is redder."""
import numpy as np
from mesh import BROW, Part, ribbon, join


def front(c, x, y):
    """The skin seen from in front, at x, y."""
    x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
    z = 5 - c["rays"].cast(np.stack([x, y, np.full(x.shape, 5.0)], -1), np.tile([0, 0, -1.0], (len(x), 1)), far=False)
    return np.stack([x, y, z], -1)


def lids(c):
    """The upper and lower edge of the left eye's opening, from the nose outward."""
    eye = c["head"][14598:14670]; mid = eye.mean(0); ys = np.linspace(mid[1] - .22, mid[1] + .22, 111); up, low = [], []
    for x in np.linspace(eye[:, 0].min() - .06, eye[:, 0].max() + .08, 40):
        z = front(c, np.full_like(ys, x), ys)[:, 2]; around = np.nanmax(z)
        hole = np.where(z < around - .16)[0]
        if len(hole) > 1:
            up.append([x, ys[min(hole[-1] + 1, 110)], 0]); low.append([x, ys[max(hole[0] - 1, 0)], 0])
    up, low = np.array(up), np.array(low)
    for e in (up, low): e[:, 2] = front(c, e[:, 0], e[:, 1])[:, 2]
    return up, low


def smooth(p, n, times=3):
    s = np.linspace(0, len(p) - 1, n); q = np.stack([np.interp(s, np.arange(len(p)), p[:, k]) for k in range(3)], 1)
    for _ in range(times): q[1:-1] = q[1:-1] * .5 + (q[:-2] + q[2:]) * .25
    return q


def both(p, t, u):
    m = p * [-1, 1, 1]
    return join([(p, t, u), (m, t[:, ::-1], u)])


def make(c):
    parts, out = [], np.array([0, .1, 1.0])
    up, low = lids(c)
    c["lids"] = (up, low)
    u = smooth(up, 18); l = smooth(low, 14); far = np.array([.040, .020, -.05])
    lash = np.concatenate([u, [u[-1] + far]]); s = np.linspace(0, 1, len(lash))
    h = c["head"]; half = (up[:, 1].mean() + low[:, 1].mean()) / 2; near = h[:, 2] > lash[:, 2].min() - .12
    over, below = near & (h[:, 1] > half + .015), near & (h[:, 1] < half - .015)          # each lid holds its own lashes, so an eye can shut
    # The left eye squeezed shut (hurt) has lashes of its own: held by the rim of the lid alone, or the lid pulls them apart, and further out, as a shut lid bulges.
    ids = np.unique(c["skin"]); ids = ids[near[ids] & (h[ids, 2] > 1.0) & (h[ids, 0] > 0)]; rim = np.zeros(len(h), bool)
    for x, y, _ in u:                            # the rim: at each place along the lid, the point that comes down furthest
        k = ids[np.linalg.norm(h[ids, :2] - [x, y], axis=1) < .045]
        if len(k): rim[k[np.argmax(c["shut"][k])]] = True
    for name, w in (("fine", .030), ("heavy", .042)):
        width = w * np.interp(s, [0, .15, .55, .85, 1], [.25, .7, 1.05, 1.15, .1])
        strip = ribbon(lash + [0, .006, .022], np.tile(out, (len(s), 1)), width)
        middle = np.repeat(lash, 2, 0)          # both edges of the strip hold on to the same place, or the lid tears it
        parts.append(Part("lash", name, "ink", *both(*strip), line=0, only=over, held=np.concatenate([middle, middle * [-1, 1, 1]])))
        mirrored = both(*strip); half_ = len(strip[0]); other = mirrored[1][mirrored[1].min(1) >= half_] - half_
        parts.append(Part("shut", name, "ink", mirrored[0][half_:], other, mirrored[2][half_:], line=0, only=over))
        parts.append(Part("shut", name, "ink", *ribbon(lash + np.stack([0 * s, 0 * s, .030 + .045 * np.sin(np.pi * s)], 1), np.tile(out, (len(s), 1)), width * .7), line=0, only=rim, held=np.repeat(lash, 2, 0)))
    s = np.linspace(0, 1, len(l))
    parts.append(Part("lid", "low", "crease", *both(*ribbon(l + [0, -.004, .012], np.tile(out, (len(s), 1)), .013 * np.interp(s, [0, .4, .9, 1], [0, .4, 1.2, .3]))), line=0, only=below))
    for name, rise in (("near", .045), ("deep", .075)):
        k = front(c, u[2:-1, 0], u[2:-1, 1] + rise * np.sin(np.linspace(.5, 2.7, len(u) - 3))) + [0, 0, .008]; s = np.linspace(0, 1, len(k))
        parts.append(Part("crease", name, "crease", *both(*ribbon(k, np.tile(out, (len(s), 1)), .015 * np.sin(np.pi * np.clip(s * .9 + .08, 0, 1)))), line=0))
    # brows: from beside the nose, over the ridge, to past the eye
    x0, x1, y = u[0, 0] - .01, u[-1, 0] + .10, up[:, 1].max()
    for name, w, arch in (("thin", .040, .045), ("plain", .066, .035), ("thick", .098, .025), ("high", .054, .058)):
        s = np.linspace(0, 1, 16); xs = x0 + (x1 - x0) * s
        ys = y + .165 + arch * np.sin(np.pi * np.clip(s, 0, 1) ** 1.35) + .012 * s
        k = front(c, xs, ys) + [0, 0, .016]
        strip = ribbon(k, np.tile(out, (16, 1)), w * 1.45 * np.interp(s, [0, .12, .5, 1], [.70, 1, .9, .12]))
        strip = (strip[0], strip[1], np.stack([strip[2][:, 0], np.tile([1.0, 0.0], 16), np.full(32, BROW)], 1))          # here the second number is up across the brow: the shader draws the hairs
        parts.append(Part("brow", name, "brow", *both(*strip), line=0))
    # the line between the lips: where the skin goes in between the two bulges
    xs, line = np.linspace(-.255, .255, 25), []
    for x in xs:
        ys = np.linspace(6.58, 6.80, 45); z = front(c, np.full_like(ys, x), ys)[:, 2]
        d = z - np.interp(ys, [ys[0], ys[-1]], [z[0], z[-1]]); line.append([x, ys[np.nanargmin(d[8:-8]) + 8], 0])
    line = np.array(line); mid = np.abs(xs) < .2
    line[:, 1] = np.polyval(np.polyfit(np.abs(xs[mid]), line[mid, 1], 2), np.abs(xs)); line[:, 2] = front(c, xs, line[:, 1])[:, 2]
    c["mouth"] = line; s = np.linspace(-1, 1, 25)
    above = np.zeros(len(c["head"]), bool); ids = np.unique(c["skin"]); h = c["head"][ids]
    above[ids] = h[:, 1] > np.interp(np.abs(h[:, 0]), np.abs(xs[12:]), line[12:, 1]) - .004
    parts.append(Part("mouth", "line", "ink", *ribbon(smooth(line, 25, 2) + [0, 0, .034], np.tile(out, (25, 1)), .021 * (.04 + .96 * (1 - s ** 2) ** .6)), line=0, only=above))
    return parts


def tint(c):
    """How red the skin is at each point: lips 1, nose, cheeks and ears a little. Kept as one number, the game decides the colour."""
    h = c["head"]; out = np.zeros(len(h)); up, low = c["lids"]; m = c["mouth"]; x, y, z = np.abs(h[:, 0]), h[:, 1], h[:, 2]
    my = np.interp(x, np.abs(m[12:, 0]), m[12:, 1]); wide = np.sqrt(np.clip(1 - (x / .27) ** 2, 0, 1))
    lips = (y < my + .085 * wide) & (y > my - .105 * wide) & (z > .9) & (x < .27)
    ex, ey = up[:, 0].mean(), low[:, 1].min()
    for px, py, r, much in ((ex + .16, ey - .22, .24, .40), (0, ey - .38, .13, .34)):
        d = np.exp(-(((x - px) / r) ** 2 + ((y - py) / (r * .75)) ** 2)) * much * (z > .6); out = np.maximum(out, d)
    ears = (x > .70) & (y > 6.9) & (y < 7.7) & (z < .6) & (z > -.2); out[ears] = np.maximum(out[ears], .45 * np.clip((x[ears] - .70) / .12, 0, 1))
    return out
