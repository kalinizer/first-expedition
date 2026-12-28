"""Smooth ink and paint on a Skia canvas: shapes from a few hand-placed points, cel shadows clipped inside them,
soft light on top, and a line that is thicker on the shadow side."""
import math
import numpy as np
import skia

SHADOW_DIR = (0.62, 0.78)          # where the dark side of things lies


def rgb(h, a=1.0):
    h = h.lstrip('#')
    return skia.Color4f(int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def mix(a, b, t):
    a, b = a.lstrip('#'), b.lstrip('#')
    return ''.join('%02x' % round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t) for i in (0, 2, 4))


def curve(pts, closed=True, tight=0.5):
    """Points are (x, y) for smooth or (x, y, 1) for a corner."""
    n = len(pts)
    p = [(float(q[0]), float(q[1])) for q in pts]
    corner = [len(q) > 2 and q[2] for q in pts]
    path = skia.Path()
    path.moveTo(*p[0])
    for i in range(n if closed else n - 1):
        a, b = p[i], p[(i + 1) % n]
        pre = p[i - 1] if (closed or i > 0) else a
        post = p[(i + 2) % n] if (closed or i + 2 < n) else b
        d = math.hypot(b[0] - a[0], b[1] - a[1]) + 1e-6
        def tan(u, v, w):                                  # centripetal-ish: never overshoots on uneven spacing
            l1 = math.hypot(v[0] - u[0], v[1] - u[1]) + 1e-6
            l2 = math.hypot(w[0] - v[0], w[1] - v[1]) + 1e-6
            tx = (v[0] - u[0]) / l1 * l2 / (l1 + l2) + (w[0] - v[0]) / l2 * l1 / (l1 + l2)
            ty = (v[1] - u[1]) / l1 * l2 / (l1 + l2) + (w[1] - v[1]) / l2 * l1 / (l1 + l2)
            return tx, ty
        t1 = ((b[0] - a[0]) / d, (b[1] - a[1]) / d) if corner[i] or (not closed and i == 0) else tan(pre, a, b)
        t2 = ((b[0] - a[0]) / d, (b[1] - a[1]) / d) if corner[(i + 1) % n] or (not closed and i == n - 2) else tan(a, b, post)
        k = d * tight * 0.70
        path.cubicTo(a[0] + t1[0] * k, a[1] + t1[1] * k, b[0] - t2[0] * k, b[1] - t2[1] * k, b[0], b[1])
    if closed:
        path.close()
    return path


def sample(path, step=2.0):
    m = skia.PathMeasure(path, False)
    L = m.getLength()
    k = max(8, int(L / step))
    out, tans = [], []
    for i in range(k):
        r = m.getPosTan(L * i / k)
        if r:
            out.append((r[0].x(), r[0].y())); tans.append((r[1].x(), r[1].y()))
    return np.array(out), np.array(tans)


class Pen:
    def __init__(self, w, h, scale=1.0, bg=None):
        self.surface = skia.Surface(int(w * scale), int(h * scale))
        self.c = self.surface.getCanvas()
        self.c.clear(skia.ColorTRANSPARENT if bg is None else rgb(bg).toColor())
        self.c.scale(scale, scale)
        self.ink = '15121c'
        self.lw = 1.0
        self.detail = 1.0
        self.flat = False          # hard edges and plain colours only, for turning a drawing into pixels

    # -- state
    def push(self, x=0, y=0, rot=0, sx=1, sy=None):
        self.c.save(); self.c.translate(x, y); self.c.rotate(rot); self.c.scale(sx, sy if sy is not None else sx)
        return self

    def pop(self):
        self.c.restore()

    def image(self):
        return self.surface.makeImageSnapshot()

    def save(self, path):
        self.image().save(path, skia.kPNG)

    # -- paint
    def paint(self, col, a=1.0, blur=0, grad=None, mode=None, radial=None):
        if self.flat:
            return skia.Paint(AntiAlias=False, Color4f=rgb(col, 1.0 if a > .45 and not blur else 0.0))
        p = skia.Paint(AntiAlias=True, Color4f=rgb(col, a))
        if grad:
            (x0, y0), (x1, y1), stops = grad
            p.setShader(skia.GradientShader.MakeLinear([skia.Point(x0, y0), skia.Point(x1, y1)], [rgb(c, al).toColor() for _, c, al in stops], [s for s, _, _ in stops]))
        if radial:
            (x0, y0), r, stops = radial
            p.setShader(skia.GradientShader.MakeRadial(skia.Point(x0, y0), r, [rgb(c, al).toColor() for _, c, al in stops], [s for s, _, _ in stops]))
        if blur:
            p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
        if mode:
            p.setBlendMode(mode)
        return p

    def fill(self, pts, col, a=1.0, **k):
        self.c.drawPath(pts if isinstance(pts, skia.Path) else curve(pts), self.paint(col, a, **k))

    def outline(self, path, w=2.0, col=None, a=1.0, low=0.35, only=None):
        """A closed line that swells on the shadow side."""
        w = w * self.lw
        P, T = sample(path)
        if len(P) < 4:
            return
        x, y = P[:, 0], P[:, 1]
        area = np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)
        N = np.stack([T[:, 1], -T[:, 0]], 1) * (1 if area > 0 else -1)
        d = N @ np.array(SHADOW_DIR)
        W = w * (low + (1.35 - low) * np.clip(d * 0.6 + 0.45, 0, 1))
        k = np.hanning(9); k /= k.sum()
        W = np.convolve(np.concatenate([W[-4:], W, W[:4]]), k, 'valid')
        o, i = P + N * W[:, None] * 0.55, P - N * W[:, None] * 0.45
        q = skia.Path()
        q.addPoly([skia.Point(*map(float, v)) for v in o], True)
        q.addPoly([skia.Point(*map(float, v)) for v in i[::-1]], True)
        q.setFillType(skia.PathFillType.kWinding)
        self.c.drawPath(q, self.paint(col or self.ink, a))

    def stroke(self, pts, w=2.0, col=None, a=1.0, taper=(0.0, 0.0), peak=0.5, blur=0, mode=None):
        """An open brush line: thin, swells at peak, thin."""
        w = w * self.lw
        P, T = sample(pts if isinstance(pts, skia.Path) else curve(pts, False), 1.5)
        n = len(P)
        t = np.linspace(0, 1, n)
        u = np.where(t < peak, t / max(peak, 1e-3), (1 - t) / max(1 - peak, 1e-3))
        e = np.where(t < peak, taper[0], taper[1])
        W = w * (e + (1 - e) * np.sin(np.clip(u, 0, 1) * math.pi / 2) ** 0.8)
        N = np.stack([T[:, 1], -T[:, 0]], 1)
        o, i = P + N * W[:, None] / 2, P - N * W[:, None] / 2
        q = skia.Path()
        q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([o, i[::-1]])], True)
        self.c.drawPath(q, self.paint(col or self.ink, a, blur=blur, mode=mode))

    # -- the workhorse
    def part(self, pts, col, shade=(), light=(), grad=None, line=2.0, shadow=None, soft=(), rim=None, inner=None, line_col=None, lit=None):
        """shade, light: lists of point lists painted inside the shape with hard edges. soft: (points, colour, alpha, blur).
        grad: ((x0,y0),(x1,y1),colour) fades the base into a colour. rim: (colour, width, dx, dy). inner(pen) draws clipped details."""
        path = pts if isinstance(pts, skia.Path) else curve(pts)
        c = self.c
        c.drawPath(path, self.paint(col))
        c.save()
        c.clipPath(path, doAntiAlias=not self.flat)
        if grad and not self.flat:
            c.drawPath(path, self.paint(col, grad=(grad[0], grad[1], [(0, grad[2], 0.0), (1, grad[2], grad[3] if len(grad) > 3 else 1.0)])))
        dark = shadow or mix(col, '1b1430', 0.45)
        for s in shade:
            c.drawPath(s if isinstance(s, skia.Path) else curve(s), self.paint(dark))
        for s in light:
            c.drawPath(s if isinstance(s, skia.Path) else curve(s), self.paint(lit or mix(col, 'ffffff', 0.22)))
        for s in soft:
            c.drawPath(curve(s[0]), self.paint(s[1], s[2], blur=s[3]))
        if inner:
            inner(self)
        if rim:
            rc, rw, dx, dy = rim
            q = skia.Path(path); q.offset(dx, dy)
            band = skia.Op(path, q, skia.PathOp.kDifference_PathOp)
            if band:
                c.drawPath(band, self.paint(rc, 0.9, blur=0 if self.flat else rw))
        c.restore()
        if line:
            self.outline(path, line, line_col)
        return path

    def glow(self, pts, col, a=0.8, blur=12):
        self.fill(pts, col, a, blur=blur, mode=skia.BlendMode.kPlus)


def _spine(root, mid, tip, step=3):
    P, T = sample(curve([root, mid, tip], False), step)
    return P, np.stack([T[:, 1], -T[:, 0]], 1), np.linspace(0, 1, len(P))


def _poly(a, b):
    q = skia.Path()
    q.addPoly([skia.Point(*map(float, v)) for v in np.concatenate([a, b[::-1]])], True)
    return q


def lock(p, root, mid, tip, w, col, dark, lite, line=1.6, strands=6, shine=None, split=2, seed=0, belly=0.32):
    """One clump of hair: narrow root, a belly, a blade-sharp tip, splitting into finer points. Strand lines and a broken
    band of light follow the same curve."""
    rng = np.random.default_rng(seed + int(abs(root[0] * 7 + tip[0] * 13 + tip[1] * 17)))
    P, N, t = _spine(root, mid, tip)
    n = len(P)
    prof = lambda t, b: np.where(t < b, 0.55 + 0.45 * np.sin(t / b * math.pi / 2), np.clip((1 - t) / (1 - b), 0, 1) ** 0.86)
    W = w * prof(t, belly)
    side = 1 if (N.mean(0) @ np.array(SHADOW_DIR)) > 0 else -1
    # finer points peeling off behind
    for k in range(split):
        s = 1 if k % 2 else -1
        o = s * w * rng.uniform(.30, .62)
        i0 = int(n * rng.uniform(.12, .34))
        r2 = tuple(P[i0] + N[i0] * o * .5)
        m2 = tuple(P[int(n * .62)] + N[int(n * .62)] * o)
        end = np.array(tip) + N[-1] * o * rng.uniform(1.1, 2.0) + (np.array(root) - np.array(tip)) * rng.uniform(.04, .22)
        P2, N2, t2 = _spine(r2, m2, tuple(end))
        W2 = w * .42 * prof(t2, .3)
        q = _poly(P2 + N2 * W2[:, None] / 2, P2 - N2 * W2[:, None] / 2)
        p.c.drawPath(q, p.paint(mix(dark, col, .55 if s * side < 0 else .25)))
        if line:
            p.outline(q, line * .7)
    q = _poly(P + N * W[:, None] / 2, P - N * W[:, None] / 2)
    c = p.c
    c.drawPath(q, p.paint(col, grad=(root, tip, [(0, mix(dark, col, .25), 1), (0.4, col, 1), (1, mix(col, dark, 0.45), 1)])))
    c.save(); c.clipPath(q, doAntiAlias=True)
    e, f = P + N * (W * 0.10 * side)[:, None], P + N * (W * 0.9 * side)[:, None]
    c.drawPath(_poly(e, f), p.paint(dark, 0.62))
    for k in range(strands):
        o = rng.uniform(-.46, .46)
        a, b = sorted(rng.uniform(0.02, 0.96, 2))
        if b - a < .3:
            b = min(.98, a + .4)
        ia, ib = int(n * a), int(n * b)
        L = P[ia:ib:5] + N[ia:ib:5] * (W[ia:ib:5] * o)[:, None]
        if len(L) > 3:
            lit = o * side < 0 and rng.random() < .55
            p.stroke([tuple(v) for v in L], w * rng.uniform(.035, .085), mix(col, lite, .5) if lit else dark, .65 if lit else .8)
    if shine:
        t0, t1, sa = shine
        for k in range(max(3, int(w / 7))):
            o = rng.uniform(-.44, .30) * 1.0
            a = t0 + rng.uniform(-.07, .05); b = t1 + rng.uniform(-.09, .09)
            ia, ib = max(0, int(n * a)), min(n - 1, int(n * b))
            L = P[ia:ib:3] + N[ia:ib:3] * (W[ia:ib:3] * -o * -side)[:, None] * 1.0
            if len(L) > 3:
                p.stroke([tuple(v) for v in L], w * rng.uniform(.06, .13), lite, sa * rng.uniform(.6, 1))
    c.restore()
    if line:
        p.outline(q, line, low=.25)
