"""Drawing to pixels without blur: the figure is painted flat, every pixel takes the colour that fills most of its cell
(dark lines win a little earlier), colours snap to fixed ramps, then stray pixels go and the edge is drawn again by hand rules."""
import numpy as np, skia
from pen import Pen

RAMPS = dict(
    ink=['0e0b14'],
    skin=['5a2c33', '8f5048', 'c4826a', 'e8b58f', 'fbdcb8'],
    hair=['14111f', '262338', '3f3c5c', '6a6a94', '9aa3cc'],
    coat=['141827', '222b3a', '33444d', '4c6266', '7b9693'],
    red=['2a0f1c', '521a28', '86282f', 'b8443a'],
    lea=['1f1218', '3b2224', '61392e', '8d5b3d', 'bd8a58'],
    pant=['17151f', '252432', '383a4c'],
    steel=['2b2f47', '4c5570', '7f8ba5', 'b7c4d6', 'eef6ff'],
    gold=['6b4a2c', 'b08a4a', 'e6c878'],
    blue=['2b5fb8', '5aa8f0', 'a9dcff', 'f4fcff'],
)


def lab(c):
    c = np.asarray(c, float) / 255
    c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    m = np.array([[.4122214708, .5363325363, .0514459929], [.2119034982, .6806995451, .1073969566], [.0883024619, .2817188376, .6299787005]])
    l = np.cbrt(c @ m.T)
    return l @ np.array([[.2104542553, .7936177850, -.0040720468], [1.9779984951, -2.4285922050, .4505937099], [.0259040371, .4072456426, -.4328636064 ]]).T


def h2(c):
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


class Palette:
    def __init__(self, ramps=RAMPS):
        self.names, cols, self.ramp, self.step = [], [], [], []
        for n, r in ramps.items():
            for i, c in enumerate(r):
                self.names.append(n + str(i)); cols.append(h2(c)); self.ramp.append(n); self.step.append(i)
        self.rgb = np.array(cols, np.uint8); self.lab = lab(cols)
        self.id = {n: i for i, n in enumerate(self.names)}
        self.dark = np.array([self.id[self.ramp[i] + '0'] for i in range(len(cols))])
        self.down = np.array([self.id[self.ramp[i] + str(max(0, self.step[i] - 1))] for i in range(len(cols))])


PAL = Palette()


def flat(draw, w, h, k, lw=1.0):
    """Paints without soft edges at k screen dots per unit."""
    p = Pen(w, h, k); p.flat = True; p.lw = lw
    draw(p)
    return p.image().toarray(colorType=skia.kRGBA_8888_ColorType)


def cells(img, n, pal=PAL, ink_at=.34, cover=.5):
    """img: flat RGBA; n: dots per pixel (an integer). Returns palette ids, -1 for empty."""
    H, W = img.shape[0] // n, img.shape[1] // n
    img = img[:H * n, :W * n]
    flatc = img.reshape(-1, 4)
    key = flatc[:, 0].astype(int) << 16 | flatc[:, 1].astype(int) << 8 | flatc[:, 2]
    u, inv = np.unique(key, return_inverse=True)
    cu = np.stack([u >> 16, u >> 8 & 255, u & 255], 1)
    d = ((lab(cu)[:, None] - pal.lab[None]) ** 2 * np.array([1.0, 2.2, 2.2])).sum(-1)
    ids = d.argmin(1)[inv].reshape(H * n, W * n)
    a = img[..., 3] > 127
    K = len(pal.names)
    ids = np.where(a, ids, K).reshape(H, n, W, n).transpose(0, 2, 1, 3).reshape(H, W, n * n)
    cnt = np.zeros((H, W, K + 1), int)
    for i in range(K + 1):
        cnt[..., i] = (ids == i).sum(-1)
    solid = cnt[..., :K].sum(-1) >= n * n * cover
    out = cnt[..., :K].argmax(-1)
    # a line is thin, so it gets the pixel before it has the majority
    out = np.where(cnt[..., 0] >= n * n * ink_at, 0, out)
    return np.where(solid, out, -1)


def nb(a, dy, dx, fill=-1):
    b = np.full_like(a, fill); H, W = a.shape
    b[max(0, -dy):H - max(0, dy), max(0, -dx):W - max(0, dx)] = a[max(0, dy):H + min(0, dy), max(0, dx):W + min(0, dx)]
    return b


def clean(a, passes=2, keep=()):
    """A pixel with no like neighbour is noise: it takes the colour most common around it."""
    a = a.copy(); keep = list(keep)
    for _ in range(passes):
        N = np.stack([nb(a, y, x) for y in (-1, 0, 1) for x in (-1, 0, 1) if (y or x)])
        same = (N == a).sum(0)
        lone = (a >= 0) & (same == 0) & ~np.isin(a, keep)
        for y, x in zip(*np.nonzero(lone)):
            v = N[:, y, x]; v = v[v >= 0]
            if len(v):
                a[y, x] = np.bincount(v).argmax()
        # crumbs hanging in the air
        a[(a >= 0) & ((N >= 0).sum(0) <= 1)] = -1
    return a


def edge(a, pal=PAL, light=(-1, -1)):
    """Selective outline: the rim pixels sink to the darkest tone of their own colour, except where the light falls, one step down there."""
    e4 = np.stack([nb(a, y, x) for y, x in ((-1, 0), (1, 0), (0, -1), (0, 1))]) < 0
    out = a.copy(); s = a >= 0
    lit = (e4[0] | e4[2]) & ~e4[1] & ~e4[3]
    dark = e4.any(0) & ~lit
    out = np.where(s & dark, pal.dark[a], out)
    return out


def rgba(a, pal=PAL):
    o = np.zeros((*a.shape, 4), np.uint8); m = a >= 0
    o[m, :3] = pal.rgb[a[m]]; o[m, 3] = 255
    return o


def show(a, path, z=6, bg=(63, 69, 80), pal=PAL):
    from PIL import Image
    o = rgba(a, pal) if a.ndim == 2 else a
    im = Image.new('RGBA', (o.shape[1], o.shape[0]), (*bg, 255)); im.alpha_composite(Image.fromarray(o))
    im.resize((im.width * z, im.height * z), 0).convert('RGB').save(path)
