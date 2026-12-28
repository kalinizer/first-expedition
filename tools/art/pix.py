"""From a drawing to pixels, without blur. The figure is painted flat and large; every pixel takes the colour that fills most of
its cell, a dark line a little earlier than that. Then lone pixels go and the edge is set by rule. Nothing is ever scaled down."""
import numpy as np, skia
from pen import Pen
from mats import RGB, ID, DARK, NAMES

UNIT = 1010 / 128            # drawing units in one game pixel: a grown man is 1010 units, 128 pixels
N = 6                        # dots per pixel while painting

_lut = np.zeros(1 << 15, np.int16)


def _lab(c):
    c = np.asarray(c, float) / 255
    c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    m = np.array([[.4122214708, .5363325363, .0514459929], [.2119034982, .6806995451, .1073969566], [.0883024619, .2817188376, .6299787005]])
    return np.cbrt(c @ m.T) @ np.array([[.2104542553, .7936177850, -.0040720468], [1.9779984951, -2.4285922050, .4505937099], [.0259040371, .4072456426, -.4328636064]]).T


_g = np.stack(np.meshgrid(*[np.arange(32) * 8 + 4] * 3, indexing='ij'), -1).reshape(-1, 3)
_lut[:] = np.concatenate([((_lab(_g[i:i + 4096])[:, None] - _lab(RGB)[None]) ** 2 * np.array([1, 2.2, 2.2])).sum(-1).argmin(1) for i in range(0, 1 << 15, 4096)])
_exact = {int(r) << 16 | int(g) << 8 | int(b): i for i, (r, g, b) in reversed(list(enumerate(RGB)))}


def paint(draw, w, h, unit=UNIT, lw=1.6, ink_at=.34, cover=.5, n=N):
    """draw(pen) works in units on a w by h pixel canvas. Returns material ids, -1 where empty."""
    p = Pen(w, h, n); p.flat = True; p.lw = lw; p.c.scale(1 / unit, 1 / unit)
    draw(p)
    img = p.image().toarray(colorType=skia.kRGBA_8888_ColorType)
    a = img[..., 3] > 127
    ys, xs = np.nonzero(a.any(1))[0], np.nonzero(a.any(0))[0]
    if len(ys) == 0:
        return np.full((h, w), -1, np.int16)
    y0, y1, x0, x1 = ys[0] // n, ys[-1] // n + 1, xs[0] // n, xs[-1] // n + 1          # only the busy part is worth counting
    img, a = img[y0 * n:y1 * n, x0 * n:x1 * n], a[y0 * n:y1 * n, x0 * n:x1 * n]
    full, (h, w) = (h, w), (y1 - y0, x1 - x0)
    key = img[..., 0].astype(np.int32) << 16 | img[..., 1].astype(np.int32) << 8 | img[..., 2]
    key = np.where(a, key, -1); some = key[key >= 0]
    u = np.unique(some[::7]); inv = np.minimum(np.searchsorted(u, key), len(u) - 1)
    if (u[inv] != key)[a].any():
        u = np.unique(some); inv = np.minimum(np.searchsorted(u, key), len(u) - 1)
    ids = np.array([_exact.get(int(k), _lut[(int(k) >> 19 & 31) << 10 | (int(k) >> 11 & 31) << 5 | (int(k) >> 3 & 31)]) for k in u])[inv.reshape(-1)].reshape(h * n, w * n)
    K = len(NAMES)
    ids = np.where(a, ids, K).reshape(h, n, w, n).transpose(0, 2, 1, 3).reshape(-1, n * n)
    busy = np.nonzero((ids != K).any(1))[0]
    cnt = np.zeros((len(busy), K + 1), np.int16)
    np.add.at(cnt, (np.repeat(np.arange(len(busy)), n * n), ids[busy].reshape(-1)), 1)
    best = cnt[:, :K].argmax(1)
    best = np.where(cnt[:, 0] >= n * n * ink_at, 0, best)
    best = np.where(cnt[:, :K].sum(1) >= n * n * cover, best, -1)
    out = np.full(h * w, -1, np.int16); out[busy] = best
    big = np.full(full, -1, np.int16); big[y0:y1, x0:x1] = out.reshape(h, w)
    return big


def shift(a, dy, dx, fill=-1):
    b = np.full_like(a, fill); H, W = a.shape
    b[max(0, -dy):H - max(0, dy), max(0, -dx):W - max(0, dx)] = a[max(0, dy):H + min(0, dy), max(0, dx):W + min(0, dx)]
    return b


def clean(a, passes=2):
    a = a.copy()
    for _ in range(passes):
        R = np.stack([shift(a, y, x) for y in (-1, 0, 1) for x in (-1, 0, 1) if (y or x)])
        lone = (a >= 0) & ((R == a).sum(0) == 0)
        for y, x in zip(*np.nonzero(lone)):
            v = R[:, y, x]; v = v[v >= 0]
            if len(v):
                a[y, x] = np.bincount(v).argmax()
        a[(a >= 0) & ((R >= 0).sum(0) <= 1)] = -1
    return a


def edge(a, thin=False):
    """The outline is the darkest step of whatever it borders, and it opens where the light falls (up and left)."""
    e = np.stack([shift(a, y, x) for y, x in ((-1, 0), (1, 0), (0, -1), (0, 1))]) < 0
    lit = (e[0] | e[2]) & ~e[1] & ~e[3]
    dark = e.any(0) & ~lit
    if thin:
        dark &= e[1] | e[3]
    return np.where((a >= 0) & dark & (a < 41), DARK[a], a)       # glowing things keep their light edge


def rgba(a, rgb=RGB):
    o = np.zeros((*a.shape, 4), np.uint8); m = a >= 0
    o[m, :3] = rgb[a[m]]; o[m, 3] = 255
    return o


def over(a, b):
    return np.where(b >= 0, b, a)


def show(a, path, z=6, bg=(63, 69, 80)):
    from PIL import Image
    o = rgba(a) if a.ndim == 2 else a
    im = Image.new('RGBA', (o.shape[1], o.shape[0]), (*bg, 255)); im.alpha_composite(Image.fromarray(o))
    im.resize((im.width * z, im.height * z), 0).convert('RGB').save(path)
